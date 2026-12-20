-- PoolAlert (the module's part *pool*): the window of the ground pool alert, MOVE!, and its moving (M24.6, SPEC-12
-- §2.4-§2.6, ui-style §3.16, SPEC-09 Q156). Lua 5.1; one ordinary unprotected frame. Threatwarden's own.
--
-- The data are the core's (Data/PoolWatch.lua): hits of one magic school that follow one another closely. That is all the
-- game says, so the window says *may* and *hypothesis* in every form and never *safe*: it cannot name what hit the player
-- or say where to go (ADR 0003). No sound, nothing in chat, no state colour: its colour is `warn` (PW-02).
--
-- The window: the word between three chevrons a side that point outwards, one line under it, six segments (one a hit, the
-- number says *6+* beyond), and the school with its icon and the hits in a row left of *hypothesis*. While *hits stopped*
-- it is quiet (border in `text-3`, a smaller word, the chevrons dim). The chevrons light one after the other, inner first,
-- in WAVE seconds, at most once a hit and twice a second; with the animations off they are always lit and the window
-- appears and goes at once. *Words only*: no chevrons and no school icon.
--
-- It works while the part is on (Vigil.PartOn: the switches `vigilwarden` and `poolalert`, `settings.vigil.enabled` and
-- `.pool.enabled`): it asks PoolWatch.Want("alert"). No frame before the first alert or the first unlock.
--
-- Locked (in play) it takes no click and no key (PW-08), except that, whenever it is shown, in a fight too, it is dragged
-- with the left button while Shift is held: it takes the mouse only for as long as Shift is down (MODIFIER_STATE_CHANGED,
-- heard only while the window is shown), lets it go when Shift is released, when the drag ends and when the window hides,
-- and saves the place where it was dropped. It is an ordinary unprotected frame: nothing protected is called. Unlocked from
-- the card, only out of combat, it has a dashed edge and a handle, shows a sample (fire, four hits), is dragged with the
-- mouse or moved with the arrow keys (NUDGE points, 1 with Shift); Enter, Esc, *Lock here*, a fight that starts and the
-- Settings window closing lock it and save. The saved place is the centre, in UIParent's units (char.ui.vigil.pool.pos,
-- per character, removed by /atw reset and *Starting position*), so a change of size does not move it; it is always kept
-- on the screen.
--
-- It always goes: the fade that hides it has a deadline of its own (FADE + GRACE) that hides it even if the animation
-- never finishes (the interface hidden with Alt-Z, a cinematic).
--
-- Bus: listens POOL_ALERT_CHANGED, COMBAT_STARTED, COMBAT_ENDED, SETTINGS_WINDOW_SHOWN, THEME_CHANGED, DISPLAY_CHANGED, CONFIG_CHANGED, only
-- while the part works; emits POOL_WINDOW_CHANGED(unlocked).
local _, mod = ...
local ns = mod and mod.ns
if not ns then return end

local L, Theme, Assets, Compat, Motion, Window, PoolWatch = ns.L, ns.Theme, ns.Assets, ns.Compat, ns.Motion, ns.Window,
	ns.PoolWatch
local type, ipairs, floor, max, min = type, ipairs, math.floor, math.max, math.min

local Pool = {}
Pool.NAME = "AzerothThreatwardenPool"
Pool.CONSUMER = "alert"
Pool.WIDTH, Pool.PAD_X, Pool.PAD_Y = 320, 14, 12
Pool.HOME_Y = 200                 -- the centre this far above the middle of the screen, over the character
Pool.SCALES = { small = 0.8, medium = 1, large = 1.25 }
Pool.SEGMENTS = 6
Pool.BORDER = 2
Pool.CHEVRON, Pool.CHEVRON_STEP, Pool.CHEVRONS = 26, 15, 3     -- the texture, its slot, how many a side
Pool.WORD_ROOM = 190              -- between the chevrons (tools/check_fonts.py measures the word in every language)
Pool.DIM = 0.3                    -- a chevron not lit
Pool.WAVE, Pool.WAVE_STEP, Pool.WAVE_APART = 0.26, 0.13, 0.5
Pool.FADE = 0.35                  -- the window goes
Pool.GRACE = 0.25                 -- seconds more than the fade before the window is hidden whatever the animation does
Pool.FIGHT = 1                    -- seconds in which COMBAT_STARTED may come before the client's lockdown
Pool.NUDGE = 8                    -- an arrow key, in points (1 with Shift)
Pool.SAMPLE = { school = "fire", hits = 4 }
-- The word tries the largest font that fits between the chevrons, then the smaller ones; the calm word too.
Pool.WORD_FONTS = { "PoolWord", "PoolWord28", "PoolWord24" }
Pool.CALM_FONTS = { "PoolCalm", "PoolWhy" }

local ROW, SEG_H, SEG_GAP, WHY_MIN, FOOT_MIN, ICON = 39, 6, 4, 22, 16, 14
local POS_PATH = "char.ui.vigil.pool.pos"
local SIZE_PATH = "account.settings.vigil.pool.size"
local DASH, DASH_OUT = 2, 5       -- the dashed edge: how thick, how far outside
local SCHOOL_KEY = { holy = "SCHOOL_HOLY", fire = "SCHOOL_FIRE", nature = "SCHOOL_NATURE", frost = "SCHOOL_FROST",
	shadow = "SCHOOL_SHADOW", arcane = "SCHOOL_ARCANE", mixed = "SCHOOL_MIXED" }
local ARROWS = { LEFT = { -1, 0 }, RIGHT = { 1, 0 }, UP = { 0, 1 }, DOWN = { 0, -1 } }
local INNER = Pool.WIDTH - 2 * Pool.PAD_X

Pool.stats = { draws = 0, waves = 0, moves = 0, deadlines = 0, shiftMoves = 0 }
local stats = Pool.stats

local running = false
local frame = nil
local unlocked = false
local fighting = false             -- COMBAT_STARTED came: the lockdown may not be on yet
local draft = nil                  -- the place moved to and not yet saved (or that could not be saved): { x, y }
local saving = false
local lastWave = -math.huge

local function get(path) return ns.Config and ns.Config:Get(path) end

local function size()
	local value = get(SIZE_PATH)
	return Pool.SCALES[value] and value or ns.Config.VIGIL_DEFAULTS.pool.size
end

-- `fighting` covers only the frame in which COMBAT_STARTED comes before the lockdown: it ends by itself, so that a
-- COMBAT_ENDED that never comes cannot keep the window locked for good.
local function inCombat() return fighting or Compat.InCombatLockdown() end

---------------------------------------------------------------------------------------------------------------------
-- The place: the centre, in UIParent's units
---------------------------------------------------------------------------------------------------------------------
local function screen()
	local parent = Compat.UIParent()
	if not parent then return nil end
	local w, h = parent:GetWidth(), parent:GetHeight()
	if not w or not h or w <= 0 or h <= 0 then return nil end
	return w, h
end

local function saved()
	local pos = get(POS_PATH)
	if not pos then return nil end
	local sw, sh = screen()
	if not sw then return nil end
	-- the saved anchor is the centre: with no size, Rect answers where it is on the screen
	local x, y = Window.Rect(pos, 0, 0, sw, sh)
	return { x = x, y = y }
end

-- The centre wanted, brought inside the screen.
local function centre()
	local sw, sh = screen()
	if not sw then return nil end
	local pos = draft or saved()
	local x, y = sw / 2, sh / 2 + Pool.HOME_Y
	if pos then x, y = pos.x, pos.y end
	local scale = Pool.SCALES[size()]
	local halfW, halfH = Pool.WIDTH * scale / 2, (frame and frame:GetHeight() or 0) * scale / 2
	x = min(max(x, halfW), max(halfW, sw - halfW))
	y = min(max(y, halfH), max(halfH, sh - halfH))
	return x, y, scale, sh, halfH
end

local placeHandle, startDrag, stopDrag, shiftChanged

local function place()
	if not frame or frame.moving then return end
	local x, y, scale, sh, halfH = centre()
	if not x then return end
	if frame.atScale ~= scale then
		frame.atScale = scale
		frame:SetScale(scale)
		frame.atX = nil
	end
	if frame.atX ~= x or frame.atY ~= y then
		frame.atX, frame.atY = x, y
		frame:ClearAllPoints()
		frame:SetPoint("CENTER", Compat.UIParent(), "BOTTOMLEFT", x / scale, y / scale)
	end
	if unlocked then placeHandle(y + halfH, sh) end
end

local function forgetPlace()
	if frame then frame.atX, frame.atY, frame.atScale = nil, nil, nil end
end

local function save()
	if not draft then return end
	local sw, sh = screen()
	if not sw then return end
	saving = true
	local ok = ns.Config:Set(POS_PATH, { point = "CENTER", relativePoint = "BOTTOMLEFT", x = draft.x, y = draft.y })
	saving = false
	if ok then draft = nil end     -- read-only data: the place is kept until the next /reload
end

---------------------------------------------------------------------------------------------------------------------
-- Drawing helpers: a text, a colour and a visibility are set only when they change
---------------------------------------------------------------------------------------------------------------------
local function setText(fs, text)
	if fs.shownText == text then return false end
	fs.shownText = text
	fs:SetText(text)
	return true
end

local function show(region, shown)
	if region:IsShown() ~= shown then region:SetShown(shown) end
end

local function ink(fs, token)
	if fs.token ~= token then
		fs.token = token
		Theme.Text(fs, token)
	end
end

local function tint(region, token)
	if region.token ~= token then
		region.token = token
		Theme.Tint(region, token)
	end
end

local function solid(region, token)
	if region.token ~= token then
		region.token = token
		Theme.Fill(region, token)
	end
end

local function newText(parent, id, token, justify)
	local fs = Theme.NewText(parent, id, token)
	fs.token, fs.font = token, id
	fs:SetJustifyH(justify or "CENTER")
	return fs
end

-- The largest of `fonts` in which `text` is at most `room` wide, the last one when none is. Kept until the text or the
-- room changes.
local function fit(fs, text, fonts, room, token)
	if fs.fitText == text and fs.fitRoom == room then
		ink(fs, token)
		return
	end
	fs.fitText, fs.fitRoom = text, room
	for i, id in ipairs(fonts) do
		if fs.font ~= id then
			fs.font, fs.token = id, nil
			fs:SetFontObject(Theme.Font(id))
		end
		fs.shownText = text
		fs:SetText(text)
		if i == #fonts or fs:GetStringWidth() <= room then break end
	end
	fs.token = nil                 -- a new font object brings its own colour
	ink(fs, token)
end

---------------------------------------------------------------------------------------------------------------------
-- The chevrons: all lit, all dim, or lighting one after the other from the word outwards
---------------------------------------------------------------------------------------------------------------------
local function light(count)
	if frame.lit == count then return end
	frame.lit = count
	for _, side in ipairs({ frame.left, frame.right }) do
		for i, chevron in ipairs(side) do chevron:SetAlpha(i <= count and 1 or Pool.DIM) end
	end
end

local function stopWave()
	if not frame or not frame.waving then return end
	frame.waving = false
	frame.waver:SetScript("OnUpdate", nil)
end

local function onWave(_, elapsed)
	frame.waveAt = frame.waveAt + (elapsed or 0)
	local count = min(Pool.CHEVRONS, 1 + floor(frame.waveAt / Pool.WAVE_STEP + 1e-6))
	light(count)
	if frame.waveAt >= Pool.WAVE - 1e-6 then stopWave() end
end

-- A hit: the chevrons light again, unless they did under WAVE_APART seconds ago (never a blink).
local function wave()
	if not frame or unlocked then return end
	local now = Compat.Now()
	if not Motion.On() or Theme.MarksMode() == "text" then return end
	if now - lastWave < Pool.WAVE_APART - 1e-6 then return end
	lastWave = now
	stats.waves = stats.waves + 1
	frame.waveAt, frame.waving = 0, true
	light(1)
	frame.waver:SetScript("OnUpdate", onWave)
end

---------------------------------------------------------------------------------------------------------------------
-- The frame
---------------------------------------------------------------------------------------------------------------------
local function chevronRow(f, mirrored)
	local l, r, t, b = Assets.IconCoords("chevron")
	if mirrored then l, r = r, l end
	local list = {}
	for i = 1, Pool.CHEVRONS do
		local tex = f:CreateTexture(nil, "ARTWORK")
		tex:SetTexture(Assets.textures.icons.path)
		tex:SetTexCoord(l, r, t, b)
		tex:SetSize(Pool.CHEVRON, Pool.CHEVRON)
		-- slot 1 is the one next to the word, so that the wave goes outwards
		local slot = (Pool.CHEVRONS - i) + 0.5
		local x = Pool.PAD_X + slot * Pool.CHEVRON_STEP
		tex:SetPoint("CENTER", f, mirrored and "TOPLEFT" or "TOPRIGHT", mirrored and x or -x,
			-(Pool.PAD_Y + ROW / 2))
		tint(tex, "warn")
		list[i] = tex
	end
	return list
end

local function build()
	local parent = Compat.UIParent()
	if not parent then return false end
	local f = CreateFrame("Frame", Pool.NAME, parent)
	f:Hide()
	f:SetFrameStrata("HIGH")
	f:SetSize(Pool.WIDTH, 124)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	if f.SetDontSavePosition then f:SetDontSavePosition(true) end   -- the place is kept in char.ui, not by the client
	f:EnableMouse(false)
	-- an edge of BORDER points: the fill of the border colour, the background inside it
	f.edge = Theme.Slice(f, "rr_fill_12", "warn", "BACKGROUND")
	f.edge.token = "warn"
	f.edge:SetAllPoints(f)
	f.back = Theme.Slice(f, "rr_fill_12", "bg", "BORDER")
	f.back:SetPoint("TOPLEFT", f, "TOPLEFT", Pool.BORDER, -Pool.BORDER)
	f.back:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -Pool.BORDER, Pool.BORDER)
	f.left, f.right = chevronRow(f, true), chevronRow(f, false)
	f.lit = Pool.CHEVRONS
	f.waver = CreateFrame("Frame", nil, f)
	f.word = newText(f, "PoolWord", "warn")
	f.word:SetPoint("CENTER", f, "TOP", 0, -(Pool.PAD_Y + ROW / 2))
	if f.word.SetWordWrap then f.word:SetWordWrap(false) end
	f.why = newText(f, "PoolWhy", "text-1")
	f.why:SetPoint("TOP", f, "TOP", 0, -(Pool.PAD_Y + ROW + 2))
	f.why:SetWidth(INNER)
	if f.why.SetWordWrap then f.why:SetWordWrap(true) end
	if f.why.SetMaxLines then f.why:SetMaxLines(2) end
	f.segments = {}
	local width = (INNER - (Pool.SEGMENTS - 1) * SEG_GAP) / Pool.SEGMENTS
	for i = 1, Pool.SEGMENTS do
		local seg = CreateFrame("Frame", nil, f)
		seg:SetSize(width, SEG_H)
		seg.outline = seg:CreateTexture(nil, "BACKGROUND")
		solid(seg.outline, "outline")
		seg.outline:SetAllPoints(seg)
		seg.hole = seg:CreateTexture(nil, "BORDER")
		solid(seg.hole, "bg")
		seg.hole:SetPoint("TOPLEFT", seg, "TOPLEFT", 1, -1)
		seg.hole:SetPoint("BOTTOMRIGHT", seg, "BOTTOMRIGHT", -1, 1)
		seg.full = seg:CreateTexture(nil, "ARTWORK")
		solid(seg.full, "warn")
		seg.full:SetAllPoints(seg)
		f.segments[i] = seg
	end
	f.icon = f:CreateTexture(nil, "ARTWORK")
	f.icon:SetTexture(Assets.textures.icons.path)
	f.icon:SetSize(ICON, ICON)
	tint(f.icon, "text-2")
	f.foot = newText(f, "Body", "text-2", "LEFT")
	if f.foot.SetWordWrap then f.foot:SetWordWrap(true) end
	f.category = newText(f, "Body", "text-2", "RIGHT")
	setText(f.category, L.CAT_HYPOTHESIS)
	-- Shift moves it while it is shown: a drag with the left button, and the mouse only while Shift is down
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function() startDrag() end)
	f:SetScript("OnDragStop", function() stopDrag() end)
	f:SetScript("OnEvent", function() shiftChanged() end)
	f:SetScript("OnShow", function(self)
		self:RegisterEvent("MODIFIER_STATE_CHANGED")
		shiftChanged()                 -- Shift may be down already
	end)
	-- hidden while dragged (the part stops, or it goes): the drag ends there, where it is, and the mouse is let go
	f:SetScript("OnHide", function(self)
		self:UnregisterEvent("MODIFIER_STATE_CHANGED")
		self.shift = false
		if self.moving then stopDrag() end
		if not unlocked then self:EnableMouse(false) end
	end)
	frame = f
	Pool.frame = f
	return true
end

-- What the window says now: the alert, or the sample while unlocked with none; nil when there is nothing to show.
local function content()
	local state, school, hits = PoolWatch.State()
	if state then return state, school, hits end
	if unlocked then return "up", Pool.SAMPLE.school, Pool.SAMPLE.hits end
	return nil
end

-- Where the lines go, from the height of the two texts that may wrap.
local function layout(f, icons)
	local why = max(WHY_MIN, floor((f.why:GetStringHeight() or 0) + 0.5))
	local footX = icons and (ICON + 4) or 0
	f.foot:SetWidth(max(60, INNER - footX - f.category:GetStringWidth() - 10))
	local foot = max(FOOT_MIN, floor((f.foot:GetStringHeight() or 0) + 0.5))
	if f.atWhy == why and f.atFoot == foot and f.atIcons == icons then return end
	f.atWhy, f.atFoot, f.atIcons = why, foot, icons
	local segTop = Pool.PAD_Y + ROW + 2 + why + 8
	local footTop = segTop + SEG_H + 7
	local width = (INNER - (Pool.SEGMENTS - 1) * SEG_GAP) / Pool.SEGMENTS
	for i, seg in ipairs(f.segments) do
		seg:ClearAllPoints()
		seg:SetPoint("TOPLEFT", f, "TOPLEFT", Pool.PAD_X + (i - 1) * (width + SEG_GAP), -segTop)
	end
	f.icon:ClearAllPoints()
	f.icon:SetPoint("TOPLEFT", f, "TOPLEFT", Pool.PAD_X, -(footTop + 1))
	f.foot:ClearAllPoints()
	f.foot:SetPoint("TOPLEFT", f, "TOPLEFT", Pool.PAD_X + footX, -footTop)
	f.category:ClearAllPoints()
	f.category:SetPoint("TOPRIGHT", f, "TOPRIGHT", -Pool.PAD_X, -footTop)
	f:SetHeight(footTop + foot + Pool.PAD_Y)
	f.atX = nil                    -- the height decides where the screen's edge is
end

local function draw(f, state, school, hits)
	stats.draws = stats.draws + 1
	local calm = state == "calm"
	local icons = Theme.MarksMode() ~= "text"
	tint(f.edge, calm and "text-3" or "warn")
	for _, side in ipairs({ f.left, f.right }) do
		for _, chevron in ipairs(side) do
			show(chevron, icons)
			tint(chevron, calm and "text-2" or "warn")
		end
	end
	local room = icons and Pool.WORD_ROOM or INNER
	if calm then
		stopWave()
		light(0)
		fit(f.word, L.POOL_OVER, Pool.CALM_FONTS, room, "text-2")
	else
		if not f.waving then light(Pool.CHEVRONS) end
		fit(f.word, L.POOL_MOVE, Pool.WORD_FONTS, room, "warn")
	end
	setText(f.why, calm and L.POOL_OVER_WHY or L.POOL_WHY)
	local filled = min(hits, Pool.SEGMENTS)
	for i, seg in ipairs(f.segments) do
		show(seg.full, i <= filled)
		solid(seg.full, calm and "text-3" or "warn")
	end
	local name = SCHOOL_KEY[school] or "SCHOOL_MIXED"
	show(f.icon, icons)
	if icons and f.iconSchool ~= school then
		f.iconSchool = school
		f.icon:SetTexCoord(Assets.IconCoords("school-" .. (SCHOOL_KEY[school] and school or "mixed")))
	end
	setText(f.foot, L.POOL_HITS:format(L[name], hits > Pool.SEGMENTS and (Pool.SEGMENTS .. "+") or tostring(hits)))
	layout(f, icons)
end

-- The window goes: the fade has ended, or its deadline came and the animation did not.
local function gone()
	local f = frame
	if not f then return end
	f.going = false
	f:Hide()
	f:SetAlpha(1)
end

local function faded()
	if frame and frame.going then gone() end
end

-- The deadline of a fade: whatever happened to its animation, the window is hidden by now. An older timer finds a
-- newer fade that is not due yet (or none) and leaves it.
local function deadline()
	local f = frame
	if not f or not f.going then return end
	if Compat.Now() - f.goingAt < Pool.FADE + Pool.GRACE - 1e-6 then return end
	stats.deadlines = stats.deadlines + 1
	Motion.Fade(f, 1, 0)
	gone()
end

local function hide(now)
	if not frame or not frame:IsShown() then return end
	stopWave()
	if now or not Motion.On() then
		Motion.Fade(frame, 1, 0)
		frame.going = false
		frame:Hide()
		return
	end
	if frame.going then
		deadline()                 -- a fade that should have ended: the animation never said so
		return
	end
	frame.going, frame.goingAt = true, Compat.Now()
	Compat.After(Pool.FADE + Pool.GRACE, deadline)
	Motion.Fade(frame, 0, Pool.FADE, faded)
end

-- Draws the window from the data, or hides it (with a fade, unless `now`).
function Pool.Redraw(now)
	local state, school, hits = nil, nil, nil
	if running then state, school, hits = content() end
	if not state then
		hide(now == true)
		return
	end
	if not frame and not build() then return end
	local f = frame
	if f.going then
		f.going = false
		Motion.Fade(f, 1, 0)       -- the fade out stops here
	elseif not f:IsShown() then
		f:SetAlpha(1)
	end
	draw(f, state, school, hits)
	place()
	if not f:IsShown() then f:Show() end
end

---------------------------------------------------------------------------------------------------------------------
-- Unlocked: the dashed edge, the handle, the mouse and the keys
---------------------------------------------------------------------------------------------------------------------
-- A side of the dashed edge: the 8 px pattern repeated along it (turned for the two upright sides).
local function dashSide(holder, upright)
	local tex = holder:CreateTexture(nil, "OVERLAY")
	tex:SetTexture(Assets.textures.dash.path, "REPEAT", "REPEAT")
	Theme.Tint(tex, "accent")
	tex.upright = upright
	return tex
end

local function setDash(tex, length)
	local n = length / 8
	if tex.upright then
		tex:SetTexCoord(0, 0, n, 0, 0, 1, n, 1)
	else
		tex:SetTexCoord(0, n, 0, 1)
	end
end

local function shiftHeld() return Compat.ModifierDown("shift") == true end

-- A drag begins: from the card's unlock (out of combat), or in play with Shift held, in a fight too.
startDrag = function()
	local f = frame
	if not f or f.moving then return end
	local byShift = not unlocked
	if byShift then
		if not (f.shift and shiftHeld()) then return end
	elseif inCombat() then
		return
	end
	f.moving, f.byShift = true, byShift
	f:StartMoving()
end

-- The drag ends where the window is. One begun with Shift saves the place at once; the unlocked one waits for the lock.
stopDrag = function()
	local f = frame
	if not f or not f.moving then return end
	f.moving = false
	f:StopMovingOrSizing()
	local sw, sh = screen()
	local pos = Window.Geometry.CurrentPos(f)
	if not (sw and pos) then
		f.byShift = false
		return
	end
	-- the client may anchor the frame by any corner: the centre in the frame's units, then in UIParent's
	local scale = f:GetScale()
	local w, h = f:GetWidth(), f:GetHeight()
	local left, top = Window.Rect(pos, w, h, sw / scale, sh / scale)
	draft = { x = (left + w / 2) * scale, y = (top - h / 2) * scale }
	stats.moves = stats.moves + 1
	forgetPlace()
	place()
	draft.x, draft.y = f.atX, f.atY     -- as brought inside the screen
	if f.byShift then
		f.byShift = false
		stats.shiftMoves = stats.shiftMoves + 1
		save()
	end
end

-- Shift went down or up (or the window appeared): the mouse is taken only while it is down, and a drag it began ends
-- with it. Unlocked from the card the mouse stays on.
shiftChanged = function()
	local f = frame
	if not f then return end
	local held = shiftHeld()
	if f.shift == held then return end
	f.shift = held
	if not held and f.moving and f.byShift then stopDrag() end
	if not unlocked then f:EnableMouse(held) end
end

local function buildChrome()
	local f = frame
	local edge = CreateFrame("Frame", nil, f)
	edge:SetPoint("TOPLEFT", f, "TOPLEFT", -(DASH_OUT + DASH), DASH_OUT + DASH)
	edge:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", DASH_OUT + DASH, -(DASH_OUT + DASH))
	edge.sides = { dashSide(edge), dashSide(edge), dashSide(edge, true), dashSide(edge, true) }
	local top, bottom, left, right = edge.sides[1], edge.sides[2], edge.sides[3], edge.sides[4]
	top:SetPoint("TOPLEFT", edge, "TOPLEFT", 0, 0)
	top:SetPoint("TOPRIGHT", edge, "TOPRIGHT", 0, 0)
	top:SetHeight(DASH)
	bottom:SetPoint("BOTTOMLEFT", edge, "BOTTOMLEFT", 0, 0)
	bottom:SetPoint("BOTTOMRIGHT", edge, "BOTTOMRIGHT", 0, 0)
	bottom:SetHeight(DASH)
	left:SetPoint("TOPLEFT", edge, "TOPLEFT", 0, 0)
	left:SetPoint("BOTTOMLEFT", edge, "BOTTOMLEFT", 0, 0)
	left:SetWidth(DASH)
	right:SetPoint("TOPRIGHT", edge, "TOPRIGHT", 0, 0)
	right:SetPoint("BOTTOMRIGHT", edge, "BOTTOMRIGHT", 0, 0)
	right:SetWidth(DASH)
	local handle = CreateFrame("Frame", nil, f)
	handle:RegisterForDrag("LeftButton")
	handle:SetScript("OnDragStart", startDrag)
	handle:SetScript("OnDragStop", stopDrag)
	handle.fill = Theme.Slice(handle, "rr_fill_8", "accent", "BACKGROUND")
	handle.fill:SetAllPoints(handle)
	handle.text = newText(handle, "BodyMedium", "on-accent")
	handle.text:SetPoint("CENTER", handle, "CENTER", 0, 0)
	setText(handle.text, L.POOL_HANDLE)
	handle:SetSize(handle.text:GetStringWidth() + 20, 24)
	f.dashes, f.handle = edge, handle
	f:SetScript("OnKeyDown", function(_, key) Pool.OnKeyDown(key) end)
end

-- The handle sits over the window, or under it when the window is at the top of the screen. `top`: the window's top edge
-- in UIParent's units; `sh`: the screen's height.
placeHandle = function(top, sh)
	local f = frame
	if not f.handle then return end
	local below = top + (DASH_OUT + DASH + f.handle:GetHeight() + 4) * f:GetScale() > sh
	if f.handle.below ~= below then
		f.handle.below = below
		f.handle:ClearAllPoints()
		if below then f.handle:SetPoint("TOP", f, "BOTTOM", 0, -(DASH_OUT + DASH + 2))
		else f.handle:SetPoint("BOTTOM", f, "TOP", 0, DASH_OUT + DASH + 2) end
	end
	local length = f:GetHeight() + 2 * (DASH_OUT + DASH)
	if f.dashes.atHeight ~= length then
		f.dashes.atHeight = length
		setDash(f.dashes.sides[1], Pool.WIDTH + 2 * (DASH_OUT + DASH))
		setDash(f.dashes.sides[2], Pool.WIDTH + 2 * (DASH_OUT + DASH))
		setDash(f.dashes.sides[3], length)
		setDash(f.dashes.sides[4], length)
	end
end

local function setKeyboard(want)
	local f = frame
	f.keys = false
	-- without SetPropagateKeyboardInput a frame that listens would swallow every key: it then never listens
	if want and f.SetPropagateKeyboardInput and not inCombat() then
		if pcall(f.SetPropagateKeyboardInput, f, true) then f.keys = true end
	end
	f:EnableKeyboard(f.keys)
end

local function mouse(on)
	frame:EnableMouse(on or frame.shift == true)
	frame.handle:EnableMouse(on)
	show(frame.dashes, on)
	show(frame.handle, on)
end

local function changed()
	if ns.Bus then ns.Bus.Emit("POOL_WINDOW_CHANGED", unlocked) end
end

function Pool.Unlocked() return unlocked end

-- Whether the part works, so that the window can be unlocked (out of combat: the card asks that itself).
function Pool.Working() return running end

-- Returns whether it is unlocked now.
function Pool.Unlock()
	if unlocked then return true end
	if not running or inCombat() then return false end
	if not frame and not build() then return false end
	if not frame.handle then buildChrome() end
	unlocked = true
	stopWave()
	mouse(true)
	frame:SetFrameStrata("DIALOG")   -- over the Settings window it is unlocked from
	if frame.Raise then frame:Raise() end
	forgetPlace()
	Pool.Redraw(true)
	light(Pool.CHEVRONS)
	setKeyboard(true)
	changed()
	return true
end

-- Locks it and saves where it is. Returns true.
function Pool.Lock()
	if not unlocked then return true end
	stopDrag()
	unlocked = false
	setKeyboard(false)
	mouse(false)
	frame:SetFrameStrata("HIGH")
	save()
	Pool.Redraw(true)
	changed()
	return true
end

function Pool.OnKeyDown(key)
	local f = frame
	if not f or not unlocked or not f.keys then return end
	if inCombat() then
		Pool.Lock()
		return
	end
	local arrow = ARROWS[key]
	local done = key == "ENTER" or key == "ESCAPE"
	f:SetPropagateKeyboardInput(not (arrow or done))
	if done then
		Pool.Lock()
	elseif arrow then
		local x, y = centre()
		if not x then return end
		local step = Compat.ModifierDown("shift") and 1 or Pool.NUDGE
		draft = { x = x + arrow[1] * step, y = y + arrow[2] * step }
		draft.x, draft.y = centre()     -- as brought inside the screen
		stats.moves = stats.moves + 1
		place()
	end
end

-- Forgets a place moved to and not saved (/atw reset).
function Pool.Forget()
	draft = nil
	forgetPlace()
	if running and frame and frame:IsShown() then Pool.Redraw() end
end

-- *Starting position*: the saved place and any other forgotten.
function Pool.ResetPosition()
	draft = nil
	saving = true
	ns.Config:Set(POS_PATH, nil)
	saving = false
	Pool.Forget()
end

---------------------------------------------------------------------------------------------------------------------
-- The life of the part
---------------------------------------------------------------------------------------------------------------------
local function alert(state)
	Pool.Redraw()
	if state == "up" then wave() end
end

-- COMBAT_STARTED may come before the client's lockdown: until then the fight is `fighting`. It ends by itself after FIGHT
-- seconds (the lockdown says it from then on), and with COMBAT_ENDED, so that it is never stuck.
local function unFight() fighting = false end

local function combatStarted()
	fighting = true
	Compat.After(Pool.FIGHT, unFight)
	Pool.Lock()
end

local function combatEnded() fighting = false end

-- The Settings window closed (the card's sample would stay for good): lock the window and save where it is.
local function settingsShown(shown)
	if shown == false then Pool.Lock() end
end

local function redraw()
	if frame and frame:IsShown() then
		forgetPlace()
		Pool.Redraw()
	end
end

local stale = false
local function configChanged(path)
	if type(path) ~= "string" then return end
	if path == "char" or path == POS_PATH then
		if saving then return end
		draft = nil
		stale = true
	elseif path == SIZE_PATH or path == "account.settings" or path == "account.settings.vigil"
		or path == "account.settings.vigil.pool" or path == "account.settings.animations" then
		stale = true
	end
	-- a batch of changes (Reset settings) draws once, at its last one
	if stale and not (ns.Config and ns.Config.more) then
		stale = false
		redraw()
	end
end

local BUS = {
	POOL_ALERT_CHANGED = alert, COMBAT_STARTED = combatStarted, COMBAT_ENDED = combatEnded, THEME_CHANGED = redraw,
	SETTINGS_WINDOW_SHOWN = settingsShown,
	DISPLAY_CHANGED = redraw, CONFIG_CHANGED = configChanged,
}

function Pool.Start()
	if running then return end
	running = true
	fighting = Compat.InCombatLockdown()
	for event, fn in pairs(BUS) do ns.Bus.On(event, fn) end
	PoolWatch.Want(Pool.CONSUMER, true)
	if PoolWatch.State() then Pool.Redraw() end
end

function Pool.Stop()
	if not running then return end
	Pool.Lock()
	running = false
	for event, fn in pairs(BUS) do ns.Bus.Off(event, fn) end
	PoolWatch.Want(Pool.CONSUMER, false)
	hide(true)
end

-- Counts and fixed words only (SPEC-11 §3.7).
function Pool.DebugLines()
	return { ("pool window: %s, %d draws, %d waves, %d moves (%d with Shift), %d hidden by the deadline"):format(
		unlocked and "unlocked" or (frame and frame:IsShown() and "shown" or "hidden"), stats.draws, stats.waves,
		stats.moves, stats.shiftMoves, stats.deadlines) }
end

mod.pool = Pool
mod.view.AddPart("pool", Pool)
ns.Vigil.RegisterPoolWindow(Pool)
