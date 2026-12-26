-- VigilPanel (the module's part *proximity*): the hostile mobs near their ESTIMATED aggro radius, out of combat
-- (M21.5, SPEC-11 §6.5-§6.7, ui-style §3.13, issue #207). Lua 5.1; ordinary unprotected frames. Threatwarden's own.
--
-- The data are the core's (Data/Proximity.lua: which mobs, the band the game's yes-or-no answers give, the estimate and the
-- state; rows with no name, asked here by token when they are drawn). The panel says at most Proximity.ROWS of them, and
-- every value says what it is: the distance is a band (detected) or unknown with its reason, the radius is *estimated*, the
-- state is a word and a shape (Far, Careful, May pull, Unknown), never colour alone and never a promise. Only mobs with a
-- nameplate are seen, and the panel says so where it matters (the empty line, the tooltip).
--
-- It works while the part is on (Vigil.PartOn: the switches `vigilwarden`, `proximity` and `rangebands`,
-- `settings.vigil.enabled` and `.proximity.enabled`): it asks Proximity.Want("panel"). It shows while the data read
-- (never in combat, never with a switch off; with the game's enemy nameplates off only that note; in a resting place only
-- with a row). No frame before the first draw.
--
-- The place (PX-03): under the Monitor window, or above it where there is no room, until the player moves it
-- (char.ui.vigil.pos, per character, removed by /atw reset). Anchored to UIParent only, with computed numbers. The panel
-- is not protected, and the protected buttons that lie over its rows (UI/VigilTarget.lua, M21.8) are neither its children
-- nor anchored to it, so they do not make it so: they follow what Panel.Rows and Panel.RowPlace say. Every Show, Hide,
-- SetPoint, SetSize and SetScale of the panel goes through `apply` (PX-04): under lockdown nothing is done and it is made
-- again at the end of the fight; a panel that could not be hidden turns transparent. While the pointer is on it the rows
-- keep their places (PX-05): a plate gone leaves its row dimmed.
--
-- The sound (off by default): a mob that *enters* May pull, never at its first reading, at most one every 8 s for a plate
-- and one every 3 s in all, silent with /atw mute. Out of combat by construction. While the rest guard is on the panel does
-- not ring: the guard's part repeats the sound (Panel.Chime).
--
-- The rest guard (M21.7, SPEC-11 §8): the header says *Rest guard* left of *estimated* and the tooltip says what it does.
-- As a ghost (§9) the panel is one line only, in its own colour, never dimmed: what may be near the spot where the ghost
-- stands, with its own tooltip. Stealthed, one more line under the rows says that mobs may notice only from closer (a
-- hypothesis; the radius does not change).
--
-- A plate that goes leaves its row at once (PLATE_REMOVED), even when its token then names another mob: a click or a tooltip
-- never passes from one mob to the other (PX-05, CK-05).
--
-- Bus: listens PROXIMITY_UPDATED, COMBAT_STARTED, COMBAT_ENDED, PLATE_REMOVED, THEME_CHANGED, DISPLAY_CHANGED,
-- CONFIG_CHANGED; only while the part works.
local _, mod = ...
local ns = mod and mod.ns
if not ns then return end

local L, Theme, Assets, Widgets, Compat = ns.L, ns.Theme, ns.Assets, ns.Widgets, ns.Compat
local Window, Proximity, RangeBands, Alerts = ns.Window, ns.Proximity, ns.RangeBands, ns.Alerts
local type, ipairs, max, min, abs = type, ipairs, math.max, math.min, math.abs

local Panel = {}
Panel.NAME = "AzerothThreatwardenVigil"
Panel.CONSUMER = "panel"
Panel.WIDTH, Panel.PAD, Panel.HEADER, Panel.ROW, Panel.ROW_GAP = 300, 8, 22, 32, 2
Panel.GAP = 8                  -- from the Monitor window, until the player moves it
Panel.DIM = 0.45               -- a row whose plate is gone, while the pointer keeps the rows still
local MORE, MORE_GAP, NOTE_GAP = 15, 3, 2
local ICON, TEXT_X, INNER = 12, 26, 284      -- inside a row
local POS_PATH = "char.ui.vigil.pos"
local WHY = { secret = "WHY_SECRET", missing = "WHY_MISSING", stale = "WHY_STALE_SHORT" }
local WORD = { far = "VIGIL_STATE_FAR", careful = "VIGIL_STATE_CAREFUL", may = "VIGIL_STATE_MAY" }
local TOKEN = { far = "text-2", careful = "near-careful", may = "near-may", unknown = "text-3" }
local ELITE = { elite = true, rareelite = true, worldboss = true }
local GHOST_WORD = { may = "VIGIL_GHOST_MAY", unknown = "VIGIL_GHOST_UNKNOWN", none = "VIGIL_GHOST_NONE" }
local GHOST_ICON = { may = "near-may", unknown = "near-unknown", none = "near-far" }
local GUARD_GAP = 8          -- between *Rest guard* and *estimated* in the header

Panel.stats = { draws = 0, sounds = 0, held = 0, locked = 0 }
local stats = Panel.stats

local running = false
local frame = nil
local pending = false          -- a change the lockdown refused
local shownUnits = {}          -- the units of the rows drawn, in their places (slot -> unit or false)
local slots = 0                -- how many places are drawn
local memory = {}              -- unit -> the last known state: what "entering May pull" is measured against
local lastSound = {}           -- unit -> when it last rang
local lastAny = -math.huge
local scaleSeen = 1            -- the scale the saved place is in

local function get(path) return ns.Config and ns.Config:Get(path) end
local function setting(key)
	local value = get("account.settings.vigil.proximity." .. key)
	if value == nil then value = ns.Config.VIGIL_DEFAULTS.proximity[key] end
	return value
end

---------------------------------------------------------------------------------------------------------------------
-- Words
---------------------------------------------------------------------------------------------------------------------
local function yards(n) return ("%d %s"):format(n, L.UNIT_DISTANCE) end

local function offsetText(n) return n == 0 and "0" or ("%+d"):format(n) end

local function whyWord(why) return L[WHY[why] or "VIGIL_WHY_NO_ANSWER"] end
Panel.WhyWord = whyWord   -- the same words for the line UI/BehindHint.lua adds to a row's tooltip

local function levelText(row)
	local level = row.level
	if level == -1 then return "??" end
	if not level then return "" end
	return ELITE[row.classification] and (level .. "+") or tostring(level)
end

-- The name to show, and the game's own one (nil when it cannot be read).
local function nameOf(unit)
	local name = Compat.Unit.Name(unit)
	if type(name) ~= "string" or name == "" or Compat.IsSecret(name) then return L.MON_UNKNOWN_MOB, nil end
	return name, name
end

-- The band as a text, and whether it says anything.
local function bandText(row)
	local text = RangeBands.Text(row.lo, row.hi)
	return text, text ~= L.VIGIL_BAND_UNKNOWN
end

---------------------------------------------------------------------------------------------------------------------
-- The data
---------------------------------------------------------------------------------------------------------------------
local function findRow(rows, count, unit)
	if not unit then return nil end
	for k = 1, count do
		if rows[k].unit == unit then return rows[k] end
	end
	return nil
end

local function wanted()
	if not running then return false end
	local reason = Proximity.Reason()
	if reason == "plates-off" then return true end
	if reason ~= nil then return false end
	if Proximity.AsGhost() then return Proximity.Ghost() ~= nil end   -- the line of a ghost, once there is one
	local _, count = Proximity.Rows()
	return count > 0 or not Proximity.Resting()
end

---------------------------------------------------------------------------------------------------------------------
-- PX-04: the frame's shape changes only outside lockdown
---------------------------------------------------------------------------------------------------------------------
local function apply(change)
	if Compat.InCombatLockdown() then
		pending = true
		stats.locked = stats.locked + 1
		return false
	end
	change()
	return true
end

-- The buttons over the rows follow every change of the panel: no button without its row (CK-05).
local function syncButtons()
	if mod.target then mod.target.Sync() end
end

local function hide()
	if not frame then return end
	if frame:IsShown() and not apply(function() frame:Hide() end) then
		frame:SetAlpha(0)
		frame.alphaShown = 0
	end
	syncButtons()
end

---------------------------------------------------------------------------------------------------------------------
-- The place (PX-03)
---------------------------------------------------------------------------------------------------------------------
local function monitorRect(sw, sh)
	local w, h = Window.Size("compact")
	local pos = get("char.ui.pos")
	local monitor = Window.frame
	if monitor and monitor.layout == "compact" then
		w, h = monitor:GetWidth(), monitor:GetHeight()
		pos = Window.Geometry.CurrentPos(monitor) or pos
	end
	local left, top = Window.Rect(pos, w, h, sw, sh)
	return left, top, h
end

local function place(width, height)
	local sw, sh = Window.Geometry.ScreenSize(frame)
	if not sw then return end
	local left, top
	local saved = get(POS_PATH)
	if saved then
		left, top = Window.Rect(saved, width, height, sw, sh)
	else
		local mleft, mtop, mheight = monitorRect(sw, sh)
		left, top = mleft, mtop - mheight - Panel.GAP
		if top - height < 0 then top = mtop + Panel.GAP + height end
	end
	left, top = Window.Clamp(left, top, width, height, sw, sh)
	if frame.atLeft == left and frame.atTop == top then return end
	if apply(function()
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", Compat.UIParent(), "BOTTOMLEFT", left, top)
	end) then frame.atLeft, frame.atTop = left, top end
end

---------------------------------------------------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------------------------------------------------
local function setText(fs, text)
	if fs.shownText == text then return false end
	fs.shownText = text
	fs:SetText(text)
	return true
end

-- The same for a name of a mob: the font follows the script of the text (ADR 0035).
local function setName(fs, text)
	if fs.shownText == text then return false end
	fs.shownText = text
	Theme.SetNameText(fs, text)
	return true
end

local function ink(fs, token)
	if fs.token ~= token then
		fs.token = token
		Theme.Text(fs, token)
	end
end

local function show(region, shown)
	if region:IsShown() ~= shown then region:SetShown(shown) end
end

local function newText(parent, id, token)
	local fs = Theme.NewText(parent, id, token)
	fs.token = token
	fs:SetJustifyH("LEFT")
	if fs.SetWordWrap then fs:SetWordWrap(false) end
	return fs
end

---------------------------------------------------------------------------------------------------------------------
-- The tooltip of a row (SPEC-11 §6.6, the order of the lines)
---------------------------------------------------------------------------------------------------------------------
function Panel.TipLines(unit)
	local rows, count = Proximity.Rows()
	local row = findRow(rows, count, unit)
	if not row then return nil end
	local lines = {}
	local function line(text) lines[#lines + 1] = text end
	local function note(text) Widgets.Tooltip.Note(lines, text) end
	local level = levelText(row)
	local name, readable = nameOf(unit)
	line(level == "" and name or (name .. ", " .. level))
	local band, known = bandText(row)
	if known then
		line(L.VIGIL_TIP_BAND:format(band))
		note(L.VIGIL_TIP_SOURCE:format(row.spells + row.items + row.interacts, row.spells, row.items, row.interacts))
	else
		line(L.VIGIL_TIP_BAND_WHY:format(whyWord(row.why)))
	end
	if row.radius then
		line(L.VIGIL_TIP_RADIUS:format(yards(row.radius)))
		if row.level == -1 then
			note(L.VIGIL_TIP_FORMULA_BOSS:format(offsetText(Proximity.offset)))
		else
			note(L.VIGIL_TIP_FORMULA:format(row.level, row.own, offsetText(Proximity.offset)))
		end
	else
		line(("%s (%s)"):format(L.VIGIL_RADIUS_UNKNOWN, whyWord(row.radiusWhy)))
	end
	if row.margin then
		-- only the least distance outside is said: the band's floor less an estimate, never where the mob is
		if row.margin > 0 then line(L.VIGIL_TIP_MARGIN:format(yards(row.margin))) else line(L.VIGIL_TIP_INSIDE) end
		local up = row.boss or ELITE[row.classification] or false
		local down = row.diff == "green" or row.diff == "grey"
		if up and not down then note(L.VIGIL_TIP_STEP_UP) elseif down and not up then note(L.VIGIL_TIP_STEP_DOWN) end
	end
	-- after the margin: whether it is behind the camera now (UI/BehindHint.lua, only while that part works)
	local behind = mod.behind and mod.behind.TipLine(unit)
	if behind then line(behind) end
	if Proximity.Guard() then note(L.VIGIL_TIP_GUARD) end
	note(L.VIGIL_TIP_LIMIT)
	local click = mod.target and mod.target.TipLine(readable)
	if click then note(click) end
	return lines
end

---------------------------------------------------------------------------------------------------------------------
-- A row
---------------------------------------------------------------------------------------------------------------------
local function drawRow(line, row)
	local marks = Theme.MarksMode()
	local icon = marks ~= "text"                   -- *Words only*: no shape, name and data start at the left
	local x = icon and TEXT_X or 8
	local state = row.state
	show(line.icon, icon)
	if icon and line.iconState ~= state then
		line.iconState = state
		line.icon:SetTexCoord(Assets.IconCoords("near-" .. state))
		Theme.Tint(line.icon, TOKEN[state])
	end
	setText(line.word, state == "unknown" and L.REPORT_UNKNOWN or L[WORD[state]])
	ink(line.word, TOKEN[state])
	local name
	name, line.who = nameOf(row.unit)
	local level = levelText(row)
	if setText(line.level, level) or line.levelWidth == nil then line.levelWidth = line.level:GetStringWidth() end
	ink(line.name, row.diff and ("diff-" .. row.diff) or "text-1")
	-- the name gives way: the word is never cut, at least 8 points apart (SPEC-11 §6.5)
	local room = max(20, INNER - 8 - line.word:GetStringWidth() - 8 - x - (level ~= "" and line.levelWidth + 4 or 0))
	local renamed = setName(line.name, name)
	if renamed then
		line.name:SetWidth(0)
		line.nameNatural = line.name:GetStringWidth()
	end
	local width = min(line.nameNatural or 0, room)
	if renamed or line.nameWidth ~= width then
		line.nameWidth = width
		line.name:SetWidth(width)
	end
	if line.x ~= x then
		line.x = x
		line.name:ClearAllPoints()
		line.name:SetPoint("TOPLEFT", line, "TOPLEFT", x, -2)
		line.band:ClearAllPoints()
		line.band:SetPoint("TOPLEFT", line, "TOPLEFT", x, -16)
	end
	local band, known = bandText(row)
	setText(line.band, band)
	ink(line.band, known and "text-1" or "text-3")
	local radius = row.radius and L.VIGIL_ROW_RADIUS:format(yards(row.radius)) or L.VIGIL_RADIUS_UNKNOWN
	setText(line.radius, " · " .. radius)
end

-- The pointer enters and leaves a row: said by the row, or by the button that covers it (UI/VigilTarget.lua).
function Panel.EnterRow(i)
	local line = frame and frame.rows[i]
	if not line then return end
	Theme.Tint(line.fill, "surface-2")
	local content = Panel.TipLines(shownUnits[i])
	if content then Widgets.Tooltip.Show(line, content, "LEFT") end
end

function Panel.LeaveRow(i)
	local line = frame and frame.rows[i]
	if not line then return end
	Theme.Tint(line.fill, "surface-1")
	if Widgets.Tooltip.Owner() == line then Widgets.Tooltip.Hide() end
	Panel.Redraw()
end

-- How many rows can be seen now: none while the panel is hidden, transparent (a hide the lockdown refused), dragged or not
-- placed yet.
function Panel.Rows()
	if not frame or not frame:IsShown() or frame.alphaShown ~= 1 or frame.moving or not frame.atLeft then return 0 end
	return slots
end

-- The readable name written in row `i`, nil for a row dimmed, or whose mob has none.
function Panel.RowName(i)
	local line = frame and frame.rows[i]
	return line and line.who or nil
end

-- Where row `i` is: left and top from the bottom left corner of UIParent, width, height, scale (the panel's own units),
-- and its frame level.
function Panel.RowPlace(i)
	return frame.atLeft + Panel.PAD,
		frame.atTop - (Panel.HEADER + Panel.ROW_GAP + (i - 1) * (Panel.ROW + Panel.ROW_GAP)),
		INNER, Panel.ROW, frame.atScale, frame.rows[i]:GetFrameLevel()
end

local function buildRow(f, i)
	local line = CreateFrame("Frame", nil, f)
	line:SetSize(INNER, Panel.ROW)
	line:SetPoint("TOPLEFT", f, "TOPLEFT", Panel.PAD, -(Panel.HEADER + Panel.ROW_GAP + (i - 1) * (Panel.ROW + Panel.ROW_GAP)))
	line:EnableMouse(true)
	line.fill = Theme.Slice(line, "rr_fill_4", "surface-1", "BACKGROUND")
	line.fill:SetAllPoints(line)
	line.icon = line:CreateTexture(nil, "ARTWORK")
	line.icon:SetTexture(Assets.textures.icons.path)
	line.icon:SetSize(ICON, ICON)
	line.icon:SetPoint("TOPLEFT", line, "TOPLEFT", 8, -4)
	line.name = newText(line, "Row", "text-1")
	line.level = newText(line, "Small", "text-2")
	line.level:SetPoint("LEFT", line.name, "RIGHT", 4, 0)
	line.word = newText(line, "Row", "text-3")
	line.word:SetPoint("TOPRIGHT", line, "TOPRIGHT", -8, -2)
	line.band = newText(line, "Small", "text-1")
	line.radius = newText(line, "Small", "text-3")
	line.radius:SetPoint("LEFT", line.band, "RIGHT", 0, 0)
	line:SetScript("OnEnter", function() Panel.EnterRow(i) end)
	line:SetScript("OnLeave", function() Panel.LeaveRow(i) end)
	line:SetScript("OnHide", function(self)
		if Widgets.Tooltip.Owner() == self then Widgets.Tooltip.Hide() end
	end)
	return line
end

---------------------------------------------------------------------------------------------------------------------
-- The line of a ghost (SPEC-11 §9): one line, its own colour, never dimmed; a region of its own, made at the first time
---------------------------------------------------------------------------------------------------------------------
local function buildGhost(f)
	local line = CreateFrame("Frame", nil, f)
	line:SetWidth(INNER)
	line:EnableMouse(true)
	line.icon = line:CreateTexture(nil, "ARTWORK")
	line.icon:SetTexture(Assets.textures.icons.path)
	line.icon:SetSize(ICON, ICON)
	line.icon:SetPoint("TOPLEFT", line, "TOPLEFT", 8, -2)
	line.text = newText(line, "Row", "near-ghost")
	if line.text.SetWordWrap then line.text:SetWordWrap(true) end
	line:SetScript("OnEnter", function(self) Widgets.Tooltip.Show(self, { L.VIGIL_GHOST_TIP }, "LEFT") end)
	line:SetScript("OnLeave", function(self) if Widgets.Tooltip.Owner() == self then Widgets.Tooltip.Hide() end end)
	line:SetScript("OnHide", function(self) if Widgets.Tooltip.Owner() == self then Widgets.Tooltip.Hide() end end)
	f.ghost = line
	return line
end

-- Draws the line at `y`; returns the height it takes.
local function drawGhost(f, state, y)
	local line = f.ghost or buildGhost(f)
	local icon = Theme.MarksMode() ~= "text"
	local x = icon and TEXT_X or 8
	show(line.icon, icon)
	if icon and line.iconState ~= state then
		line.iconState = state
		line.icon:SetTexCoord(Assets.IconCoords(GHOST_ICON[state]))
		Theme.Tint(line.icon, "near-ghost")
	end
	if line.x ~= x then
		line.x = x
		line.text:ClearAllPoints()
		line.text:SetPoint("TOPLEFT", line, "TOPLEFT", x, 0)
		line.text:SetWidth(INNER - x - 8)
	end
	setText(line.text, L[GHOST_WORD[state]])
	local height = max(16, line.text:GetStringHeight() or 16)
	if line.y ~= y or line.height ~= height then
		line.y, line.height = y, height
		line:ClearAllPoints()
		line:SetPoint("TOPLEFT", f, "TOPLEFT", Panel.PAD, -(y + NOTE_GAP))
		line:SetHeight(height)
	end
	show(line, true)
	return NOTE_GAP + height
end

---------------------------------------------------------------------------------------------------------------------
-- The frame
---------------------------------------------------------------------------------------------------------------------
local function savePlace()
	local sw, sh = Window.Geometry.ScreenSize(frame)
	local pos = Window.Geometry.CurrentPos(frame)
	if not (sw and pos) then return end
	local left, top = Window.Rect(pos, frame:GetWidth(), frame:GetHeight(), sw, sh)
	ns.Config:Set(POS_PATH, { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = left, y = top })
	frame.atLeft, frame.atTop = nil, nil
end

local function build()
	local parent = Compat.UIParent()
	if not parent then return false end
	local f = CreateFrame("Frame", Panel.NAME, parent)
	f:Hide()
	f:SetFrameStrata("MEDIUM")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	if f.SetDontSavePosition then f:SetDontSavePosition(true) end   -- the place is kept in char.ui, not by the client
	f:EnableMouse(true)
	f.skin = Theme.Panel(f, { radius = 8, fill = "bg", border = "border" })

	local header = CreateFrame("Frame", nil, f)
	header:SetHeight(Panel.HEADER)
	header:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	header:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
	header:EnableMouse(true)
	header:RegisterForDrag("LeftButton")
	header:SetScript("OnDragStart", function()
		if Window:IsLocked() then return end
		f.moving = true
		syncButtons()
		f:StartMoving()
	end)
	header:SetScript("OnDragStop", function()
		if not f.moving then return end
		f.moving = false
		f:StopMovingOrSizing()
		savePlace()
		Panel.Redraw()
	end)
	header:SetScript("OnLeave", function() Panel.Redraw() end)
	f.header = header
	f.title = newText(header, "Row", "text-2")
	f.title:SetPoint("LEFT", header, "LEFT", Panel.PAD, 0)
	f.category = newText(header, "Small", "text-3")
	f.category:SetPoint("RIGHT", header, "RIGHT", -Panel.PAD, 0)
	setText(f.title, L.VIGIL_PANEL_TITLE)
	setText(f.category, L.CAT_ESTIMATED)
	f.guard = newText(header, "Small", "accent-text")
	f.guard:SetPoint("RIGHT", f.category, "LEFT", -GUARD_GAP, 0)
	f.guard:Hide()

	f.rows = {}
	f.more = newText(f, "Small", "text-3")
	f.note = newText(f, "Small", "text-2")
	if f.note.SetWordWrap then f.note:SetWordWrap(true) end
	f.note:SetWidth(INNER)
	f.stealth = newText(f, "Small", "text-2")
	if f.stealth.SetWordWrap then f.stealth:SetWordWrap(true) end
	f.stealth:SetWidth(INNER)
	f.stealth:Hide()
	f:SetScript("OnLeave", function() Panel.Redraw() end)
	-- hidden while dragged (a fight starts): the drag ends there, else the panel would never be placed again
	f:SetScript("OnHide", function(self)
		if self.moving then
			self.moving = false
			self:StopMovingOrSizing()
			self.atLeft, self.atTop = nil, nil
		end
	end)
	frame = f
	Panel.frame = f
	return true
end

-- The note under the rows, or nil. An empty list is said only when every plate seen was read and none was unreadable
-- (VW-04): a panel that does not know must not look like an empty one.
local function noteFor(count)
	if Proximity.Reason() == "plates-off" then return L.PLATES_OFF_NOTE end
	if count > 0 then return nil end
	local unreadable = Proximity.Unreadable()
	if unreadable > 0 then return L.VIGIL_UNREADABLE:format(unreadable) end
	if Proximity.Complete() then return L.VIGIL_EMPTY end
	return nil
end

-- *Rest guard* in the header; the title gives way to it, so the two never overlap in a longer language.
local function drawGuard(f, on)
	show(f.guard, on)
	if on then setText(f.guard, L.VIGIL_GUARD) end
	-- the title's own width, measured before any width is set on it; 0 lets it be as wide as its text
	f.titleNatural = f.titleNatural or f.title:GetStringWidth()
	local width = 0
	if on then
		local room = INNER - f.category:GetStringWidth() - f.guard:GetStringWidth() - 2 * GUARD_GAP
		width = max(20, min(f.titleNatural, room))
	end
	if f.titleWidth ~= width then
		f.titleWidth = width
		f.title:SetWidth(width)
	end
end

-- Draws the panel from the data, or hides it.
function Panel.Redraw()
	if not wanted() then hide() return end
	if not frame and not build() then return end
	local f = frame
	stats.draws = stats.draws + 1
	local rows, count = Proximity.Rows()
	local off = Proximity.Reason() == "plates-off"
	local asGhost = Proximity.AsGhost()
	if off then count = 0 end
	local still = f:IsShown() and f:IsMouseOver() and slots > 0 and not off and not asGhost
	if not still then
		slots = min(count, Proximity.ROWS)
		for i = 1, slots do shownUnits[i] = rows[i].unit end
		for i = slots + 1, Proximity.ROWS do shownUnits[i] = false end
	end
	local here = 0
	for i = 1, Proximity.ROWS do
		local line = f.rows[i]
		if i <= slots then
			if not line then
				line = buildRow(f, i)
				f.rows[i] = line
			end
			local row = findRow(rows, count, shownUnits[i])
			if row then
				here = here + 1
				drawRow(line, row)
			else
				line.who = nil
			end
			local alpha = row and 1 or Panel.DIM
			if line.alpha ~= alpha then
				line.alpha = alpha
				line:SetAlpha(alpha)
			end
			show(line, true)
		elseif line then
			line.who = nil
			show(line, false)
		end
	end
	local y = Panel.HEADER + slots * (Panel.ROW + Panel.ROW_GAP)
	local more = count - here
	show(f.more, more > 0)
	if more > 0 then
		setText(f.more, L.VIGIL_MORE:format(more))
		if f.moreY ~= y then
			f.moreY = y
			f.more:ClearAllPoints()
			f.more:SetPoint("TOPLEFT", f, "TOPLEFT", Panel.PAD, -(y + MORE_GAP))
		end
		y = y + MORE_GAP + MORE
	end
	-- a ghost has no empty or unreadable note: its own line says what it knows
	local note = slots == 0 and (off or not asGhost) and noteFor(count) or nil
	show(f.note, note ~= nil)
	if note then
		setText(f.note, note)
		if f.noteY ~= y then
			f.noteY = y
			f.note:ClearAllPoints()
			f.note:SetPoint("TOPLEFT", f, "TOPLEFT", Panel.PAD, -(y + NOTE_GAP))
		end
		y = y + NOTE_GAP + (f.note:GetStringHeight() or 15)
	end
	local word = asGhost and not off and Proximity.Ghost() or nil
	if word and GHOST_WORD[word] then
		y = y + drawGhost(f, word, y)
	elseif f.ghost then
		show(f.ghost, false)
	end
	local stealth = not asGhost and not off and Proximity.Stealthed()
	show(f.stealth, stealth)
	if stealth then
		setText(f.stealth, L.VIGIL_STEALTH)
		if f.stealthY ~= y then
			f.stealthY = y
			f.stealth:ClearAllPoints()
			f.stealth:SetPoint("TOPLEFT", f, "TOPLEFT", Panel.PAD, -(y + NOTE_GAP))
		end
		y = y + NOTE_GAP + (f.stealth:GetStringHeight() or 15)
	end
	drawGuard(f, Proximity.Guard())
	local height = y + Panel.PAD
	local scale = get("char.ui.scale") or 1
	if f.atScale ~= scale then
		if apply(function() f:SetScale(scale) end) then f.atScale, f.atLeft = scale, nil end
	end
	if f.atHeight ~= height then
		if apply(function() f:SetSize(Panel.WIDTH, height) end) then f.atHeight = height end
	end
	if not f.moving then place(Panel.WIDTH, height) end
	if f.alphaShown ~= 1 then
		f.alphaShown = 1
		f:SetAlpha(1)
	end
	if not f:IsShown() then apply(function() f:Show() end) end
	syncButtons()
	-- the tooltip under the pointer says what the row says now
	local owner = Widgets.Tooltip.Owner()
	if owner then
		for i = 1, slots do
			if f.rows[i] == owner then
				local content = Panel.TipLines(shownUnits[i])
				if content then Widgets.Tooltip.Show(owner, content, "LEFT") end
				break
			end
		end
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The sound (VW-06, SPEC-09 Q131)
---------------------------------------------------------------------------------------------------------------------
-- One sound of the proximity, unless the last one was under SOUND.any seconds ago; true when it played. The rest guard
-- rings through it too, so the two never sound together.
function Panel.Chime()
	local now = Compat.Now()
	if now - lastAny < Proximity.SOUND.any - 1e-9 then return false end
	if not Compat.PlaySound(Alerts.SOUND_KIT) then return false end
	lastAny = now
	stats.sounds = stats.sounds + 1
	return true
end

local function ring(unit)
	local now = Compat.Now()
	if now - (lastSound[unit] or -math.huge) < Proximity.SOUND.mob - 1e-9 then
		stats.held = stats.held + 1
		return
	end
	if Panel.Chime() then lastSound[unit] = now else stats.held = stats.held + 1 end
end

-- What entered May pull since the last update. A mob's first known state is never a sound.
local function listen()
	if Proximity.Reason() ~= nil or Proximity.AsGhost() then
		for unit in pairs(memory) do memory[unit] = nil end
		return
	end
	local rows, count = Proximity.Rows()
	-- with the rest guard on its part rings instead (RG-04)
	local audible = setting("sound") == true and not Alerts.IsMuted() and not Proximity.Guard()
	for k = 1, count do
		local row = rows[k]
		local state = row.state
		if state ~= "unknown" then
			local before = memory[row.unit]
			memory[row.unit] = state
			if audible and state == "may" and before and before ~= "may" then ring(row.unit) end
		end
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The life of the part
---------------------------------------------------------------------------------------------------------------------
local function updated()
	listen()
	Panel.Redraw()
end

local function combatStarted()
	for unit in pairs(memory) do memory[unit] = nil end
	slots = 0
	hide()                       -- at once, before the lockdown, with no fade
end

local function combatEnded()
	pending = false
	Panel.Redraw()
end

local function plateRemoved(unit)
	memory[unit] = nil
	for i = 1, slots do
		if shownUnits[i] == unit then
			shownUnits[i] = false
			frame.rows[i].who = nil
			syncButtons()
		end
	end
end

local function configChanged(path)
	if type(path) ~= "string" then return end
	if path == "char.ui.scale" then
		-- the saved offsets are in the units of the window: converted, so that the panel stays where it is
		local pos = get(POS_PATH)
		local old, new = scaleSeen, get("char.ui.scale") or 1
		scaleSeen = new
		if pos and old ~= new then
			ns.Config:Set(POS_PATH, { point = pos.point, relativePoint = pos.relativePoint, x = pos.x * old / new,
				y = pos.y * old / new })
		end
		if frame then Panel.Redraw() end
	elseif frame and (path == "char" or path == POS_PATH or path == "char.ui.pos" or path:find("^char%.ui%.size%.")) then
		frame.atLeft, frame.atTop = nil, nil
		Panel.Redraw()
	end
end

local BUS = {
	PROXIMITY_UPDATED = updated, COMBAT_STARTED = combatStarted, COMBAT_ENDED = combatEnded,
	PLATE_REMOVED = plateRemoved, THEME_CHANGED = Panel.Redraw, DISPLAY_CHANGED = Panel.Redraw,
	CONFIG_CHANGED = configChanged,
}

-- A panel stopped in a fight could only be made transparent (PX-04), and its listener of the fight's end is gone with
-- the others: this one hides it then (M23.5, SPEC-03 §8.5: a function off shows no frame).
local function hideLater()
	ns.Bus.Off("COMBAT_ENDED", hideLater)
	if not running then hide() end
end

function Panel.Start()
	if running then return end
	running = true
	ns.Bus.Off("COMBAT_ENDED", hideLater)
	scaleSeen = get("char.ui.scale") or 1
	for event, fn in pairs(BUS) do ns.Bus.On(event, fn) end
	-- another consumer may have the data read already, with nothing new to say: drawn on the next frame, never inside
	-- the one that changed the setting (SPEC-11 §13.3)
	if Proximity.active then Compat.After(0, Panel.Redraw) end
	Proximity.Want(Panel.CONSUMER, true)
end

function Panel.Stop()
	if not running then return end
	running = false
	for event, fn in pairs(BUS) do ns.Bus.Off(event, fn) end
	Proximity.Want(Panel.CONSUMER, false)
	for unit in pairs(memory) do memory[unit] = nil end
	slots = 0
	hide()
	if frame and frame:IsShown() then ns.Bus.On("COMBAT_ENDED", hideLater) end
end

-- Words and counts only (SPEC-11 §3.7): never a name, a token or a value of a mob.
function Panel.DebugLines()
	return { ("panel: %s, %d rows, %d draws, sounds %d (held %d), refused by lockdown %d%s"):format(
		frame and frame:IsShown() and "shown" or "hidden", slots, stats.draws, stats.sounds, stats.held, stats.locked,
		pending and ", waiting for the end of the fight" or "") }
end

mod.panel = Panel
mod.view.AddPart("proximity", Panel)
