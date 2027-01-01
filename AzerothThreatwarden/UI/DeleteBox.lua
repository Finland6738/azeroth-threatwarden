-- DeleteBox: the one question before a recording is deleted (M18.11, SPEC-05 §2.5): the report's Delete, *Delete all...*
-- and *Delete all recordings* of the Settings all come here. Lua 5.1; no game API is named (ARC-02). Threatwarden's own.
--
--   DeleteBox.Open(over, ids, done)  asks over the window `over`: how many, about how many KB, cannot be undone. Only the
--                                    recordings of `ids` that are there and closed now are counted, and only those go: one
--                                    that ends meanwhile is kept. done(count, why) after the deletion, or at once with
--                                    count 0 and why ("read-only", "recording", "unknown", "off") when nothing can go
--   DeleteBox.Frame(over)            the dialog of `over`, nil until it opened
--
-- A double click deletes nothing: the button that deletes waits ARM seconds before it can be pressed. Closing the window
-- under it closes it, and so does Escape.
local _, ns = ...

local L, Widgets, Compat = ns.L, ns.Widgets, ns.Compat
local ipairs, max, floor = ipairs, math.max, math.floor

local Box = {}
ns.DeleteBox, ns.modules.DeleteBox = Box, Box
Box.ARM = 0.5
Box.WIDTH, Box.HEIGHT, Box.PAD = 400, 176, 20
local made = {}

function Box.Frame(over) return made[over or Compat.UIParent()] end

local function build(over)
	local d = Widgets.Dialog(over, nil, { width = Box.WIDTH, height = Box.HEIGHT })
	local c, pad = d.content, Box.PAD
	d.title = Widgets.Text(c, "H2", "text-1", "LEFT")
	d.title:SetWordWrap(true)
	d.title:SetPoint("TOPLEFT", c, "TOPLEFT", pad, -pad)
	d.title:SetWidth(Box.WIDTH - 2 * pad)
	d.note = Widgets.Text(c, "Body", "text-2", "LEFT")
	d.note:SetWordWrap(true)
	d.note:SetPoint("TOPLEFT", d.title, "BOTTOMLEFT", 0, -8)
	d.note:SetWidth(Box.WIDTH - 2 * pad)
	d.confirm = Widgets.Button(c, { text = "", style = "danger", onClick = function()
		local ok, count = ns.Storage.DeleteMany(d.ids)
		d:Close()
		if d.done then d.done(ok and count or 0, not ok and count or nil) end
	end })
	d.confirm:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -pad, pad)
	d.cancel = Widgets.Button(c, { text = L.DELETE_CANCEL, style = "ghost", onClick = function() d:Close() end })
	d.cancel:SetPoint("RIGHT", d.confirm, "LEFT", -16, 0)
	-- closed with the window under it, not back with it: the list it counted may not be what it was
	d:HookScript("OnHide", function(self) if self:IsShown() then self:Hide() end end)
	return d
end

-- Why one of `ids` cannot go.
local function refused(headers, ids)
	for _, h in ipairs(headers) do
		if h.id == ids[1] then return h.open and "recording" or "unknown" end
	end
	return "unknown"
end

function Box.Open(over, ids, done)
	local Storage = ns.Storage
	local config = ns.Config
	if config and config:IsReadOnly("account") then return done and done(0, "read-only") end
	local wanted = {}
	for _, id in ipairs(ids) do wanted[id] = true end
	local headers, picked, bytes, one = Storage.List(), {}, 0, nil
	for _, h in ipairs(headers) do
		if wanted[h.id] and not h.open then
			picked[#picked + 1] = h.id
			bytes, one = bytes + (h.bytes or 0), h
		end
	end
	if #picked == 0 then return done and done(0, refused(headers, ids)) end

	over = over or Compat.UIParent()
	local d = made[over]
	if not d then
		d = build(over)
		made[over] = d
	end
	d.ids, d.done = picked, done
	local count = #picked
	if count == 1 then
		local length = type(one.dur) == "number" and ns.Report.Time(one.dur) or L.REPORT_UNKNOWN
		d.title:SetText(L.DELETE_TITLE_ONE:format(ns.ReportWords.DateText(one.started), length))
		d.confirm:SetLabel(L.DELETE_CONFIRM_ONE)
	else
		d.title:SetText(L.DELETE_TITLE_ALL:format(count))
		d.confirm:SetLabel(L.DELETE_CONFIRM_ALL:format(count))
	end
	d.note:SetText(L.DELETE_NOTE:format(ns.ReportWords.SizeText(max(1, floor(bytes / 1024 + 0.5)))))
	d.confirm:SetEnabled(false)
	d.token = (d.token or 0) + 1
	local mine = d.token
	local function arm() if mine == d.token then d.confirm:SetEnabled(true) end end
	if not Compat.After(Box.ARM, arm) then arm() end
	d:Open()
	return d
end
