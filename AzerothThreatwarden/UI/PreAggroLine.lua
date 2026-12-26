-- PreAggroLine: the line of the pre-aggro hint in the Monitor tab (SPEC-07 §9.6, M13.4; docs/specs/ui-style.md; ADR
-- 0003). Threatwarden's own. Lua 5.1; one ordinary unprotected frame, built by UI/ThreatList.lua like the Coach strip.
--
-- Out of combat, in the place of the pull bar and as high (20 pt): the count of Data/PreAggro.lua with *may join a pull*
-- and the word of its category (hypothesis), or why there is no count. It reads that module's state only: no game API,
-- no name, no distance, nothing on a plate (PA-01, PA-03). There is no line with the switch or the setting off, in
-- combat, alone outside an instance, or in the demo (the demo is a fight, PA-05).
--
-- In a narrow window the sentence does not fit: the line then shows its short form (SPEC-09 Q78) and the tooltip
-- always begins with the full sentence. The word *hypothesis* stands on its own at the right, so it is never cut.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local PreAggroLine = {}
ns.PreAggroLine, ns.modules.PreAggroLine = PreAggroLine, PreAggroLine

local L, Widgets, Theme = ns.L, ns.Widgets, ns.Theme
local max = math.max

PreAggroLine.HEIGHT = 20
local PAD, GAP = 8, 6
local DOT = "· "   -- the separator of the line, no word

-- The reasons without a line: nothing to say there (§9.5).
local ABSENT = { off = true, combat = true, solo = true }

local function demoOn() return ns.Demo ~= nil and ns.Demo.IsActive() end

local function model()
	local PA = ns.PreAggro
	if PA and PA.enabled and PA.On() then return PA end
	return nil
end

function PreAggroLine.Present()
	local PA = model()
	if not PA or demoOn() or (ns.addon and ns.addon.inCombat) then return false end
	return not ABSENT[PA.state.reason or ""]
end

-- The words of a state: the full sentence, the short one, and whether it is a count that may matter for a pull (the
-- word of the hypothesis goes with it).
function PreAggroLine.Words(state)
	local count, unknown, reason = state.count, state.unknown, state.reason
	if reason == "plates-off" then
		return L.PREAGGRO_PLATES_OFF, L.PREAGGRO_PLATES_OFF_SHORT, false
	end
	if reason or count == nil then
		local why = L[reason == "secret" and "PREAGGRO_SECRET" or "PREAGGRO_UNAVAILABLE"]
		local text = L.PREAGGRO_UNKNOWN:format(why)
		return text, text, false
	end
	if count == 0 then
		if unknown > 0 then
			local text = L.PREAGGRO_NONE_COUNTED:format(unknown)
			return text, text, false
		end
		return L.PREAGGRO_ZERO, L.PREAGGRO_ZERO_SHORT, false
	end
	local one = count == 1
	if unknown > 0 then
		if one then
			return L.PREAGGRO_ATLEAST_ONE:format(unknown), L.PREAGGRO_ATLEAST_SHORT_ONE, true
		end
		return L.PREAGGRO_ATLEAST:format(count, unknown), L.PREAGGRO_ATLEAST_SHORT:format(count), true
	end
	if one then return L.PREAGGRO_COUNT_ONE, L.PREAGGRO_SHORT_ONE, true end
	return L.PREAGGRO_COUNT:format(count), L.PREAGGRO_SHORT:format(count), true
end

-- The tooltip: the full sentence, what is counted, what can never be known, and what the count needs.
function PreAggroLine.TooltipLines()
	local PA = model()
	if not PA then return nil end
	local full, _, hypothesis = PreAggroLine.Words(PA.state)
	if hypothesis then full = full .. " " .. DOT .. L.CAT_HYPOTHESIS end
	local lines = { full, L.PREAGGRO_TIP_COUNTS, L.PREAGGRO_TIP_CATEGORY, L.PREAGGRO_TIP_NEVER, L.PREAGGRO_TIP_ZERO }
	Widgets.Tooltip.Note(lines, L.PREAGGRO_TIP_PLATES)
	Widgets.Tooltip.Note(lines, L.PLATES_KEY_NOTE)
	return lines
end

local Line = {}

local function setText(self, fs, text)
	if fs.shownText == text then return end
	fs.shownText = text
	fs:SetText(text)
	self.writes = self.writes + 1
end

function Line:Draw()
	local PA = model()
	if not PA then return end
	local full, short, hypothesis = PreAggroLine.Words(PA.state)
	local width = self.contentWidth or self:GetWidth()
	local room = width - 2 * PAD
	if hypothesis then
		setText(self, self.tag, DOT .. L.CAT_HYPOTHESIS)
		room = room - self.tag:GetStringWidth() - GAP
		self.tag:Show()
	else
		self.tag:Hide()
	end
	self.text:SetWidth(0)          -- natural width first: the width of the last draw would bound the measure
	setText(self, self.text, full)
	if self.text:GetStringWidth() > room then setText(self, self.text, short) end
	self.text:SetWidth(max(10, room))
	if Widgets.Tooltip.Owner() == self then Widgets.Tooltip.Show(self, PreAggroLine.TooltipLines(), "BOTTOM") end
end

function Line:Layout(width)
	self.contentWidth = width
end

-- Builds the line in `parent`; the caller anchors it and shows it while Present().
function PreAggroLine.Build(parent)
	local f = CreateFrame("Frame", nil, parent)
	for name, fn in pairs(Line) do f[name] = fn end
	f.writes = 0
	f:SetHeight(PreAggroLine.HEIGHT)
	f.fill = Theme.Slice(f, "rr_fill_4", "surface-2", "BACKGROUND")
	f.fill:SetAllPoints(f)
	f.text = Theme.NewText(f, "Small", "text-2")
	f.text:SetPoint("LEFT", f, "LEFT", PAD, 0)
	f.text:SetJustifyH("LEFT")
	if f.text.SetWordWrap then f.text:SetWordWrap(false) end
	f.tag = Theme.NewText(f, "Small", "text-2")
	f.tag:SetPoint("RIGHT", f, "RIGHT", -PAD, 0)
	f.tag:Hide()
	f:EnableMouse(true)
	Widgets.Tooltip.Attach(f, PreAggroLine.TooltipLines, "BOTTOM")
	-- a line that goes (a pull) takes its tooltip with it
	f:SetScript("OnHide", function(self)
		if Widgets.Tooltip.Owner() == self then Widgets.Tooltip.Hide() end
	end)
	f:Hide()
	return f
end

if ns.addon then ns.addon.PreAggroLine = PreAggroLine end
