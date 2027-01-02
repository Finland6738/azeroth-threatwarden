-- Mock client, part 3: what this addon's tests ask of the widgets of the kit (M28.3). Threatwarden's own; the helpers of
-- our old 20_frames.lua and 25_ui.lua, which came from Azeroth Accord (same owner, GPL-3.0), over the kit's widgets.
--
-- What a widget was told and has no getter in the client is asked with Mock.Look(widget), of the kit.
--
-- Where this file takes the place of the kit:
--   * the screen is 1920 x 1080 pixels and UIParent 1920 x 1080 points at scale 1, the sizes our tests were written
--     with (the kit's is 768 units high with the scale of the client, which also leaves fractions in every place);
--     UIParent:SetSize gives another;
--   * a text is measured as our tests were written: 6 points a character, 12 a wide one, and 12 high (the kit takes
--     half the height of the font a character). Neither is the client, which measures the glyphs of the font;
--   * a size that is not a number is refused with the client's message, and a text that is a number is read as it
--     [the kit has its own words and refuses the text];
--   * OnSizeChanged also runs inside the read that resolves the new size (GetWidth, GetHeight, GetSize, GetRect), not
--     only at the next frame as the kit has it (its fact W14). A handler that runs in the middle of the code that asked
--     is the worse case, and it showed a defect of UI/Window.lua once;
--   * Mock.cursor is in points of UIParent, Mock.mouseOver says which widget the pointer is over, Mock.modifiers the keys
--     that are held.
--
-- Reading and changing widgets where the client has no question: Mock.Alpha(frame), Mock.IsShown(frame) (neither is a
-- call of the addon, so the plates' log does not have it), Mock.GivenWidth(region), Mock.Fill(texture), Mock.Parts(widget),
-- Mock.Template(frame), Mock.Forget(widget, name); for the allocation budgets Mock.Override(method, fn),
-- Mock.QuietColour(name), Mock.QuietTexCoord, Mock.QuietPoint.
-- Gives the tests: Mock.RunScript(widget, script, ...), Mock.frames, Mock.AllEvents(), Mock.VisibleFrames(),
-- Mock.animGroups, Mock.TypeInto(edit, text), Mock.keyboardFocus, Mock.PressKey(frame, key), Mock.PressEscape(after),
-- Mock.blocked, Mock.RunOnUpdate(elapsed), Mock.Moving(frame), Mock.Sizing(frame), Mock.RemoveMethod(name),
-- Mock.missingFonts, Mock.missingTextures, Mock.TooltipLines(tooltip), Mock.TextWidth(text).
local Mock, H = ...
local W = Mock.world
local ui = Mock.ui
local records = ui.records

local function wrap(methods, name, make)
	local plain = methods[name]
	methods[name] = make(plain)
end

-- The screen --------------------------------------------------------------------------------------------------------
-- The pixels of the screen and what is on it (41_addons.lua), kept through Mock.Reload.
W.screen = W.screen or { width = 1920, height = 1080, cinematic = false, scene = false, panels = {} }
Mock.screen = W.screen
-- The kit's UIParent is the screen itself: 768 units high, and it cannot be given a size. Here it is a frame of
-- 1920 x 1080 at scale 1 at the bottom left of a root of the screen that is no widget.
local screen = {}
records[screen] = { object = screen, screenRoot = true, points = {}, shown = true }
local root = records[UIParent]
root.screenRoot, root.scale, root.width, root.height = nil, 1, 1920, 1080
root.points = { { point = "BOTTOMLEFT", to = screen, toPoint = "BOTTOMLEFT", x = 0, y = 0 } }
function GetPhysicalScreenSize() return Mock.screen.width, Mock.screen.height end
function GetScreenWidth() return UIParent:GetWidth() end
function GetScreenHeight() return UIParent:GetHeight() end

-- Sizes -------------------------------------------------------------------------------------------------------------
local region = ui.ScriptRegion.methods

local USAGE = { SetWidth = "width", SetHeight = "height", SetSize = "x, y" }
local function asNumber(value, method)
	local number = tonumber(value)
	if number == nil then
		error("bad argument #1 to '" .. method .. "' (Usage: self:" .. method .. "(" .. USAGE[method] .. "))", 3)
	end
	return number
end
for _, name in ipairs({ "SetWidth", "SetHeight" }) do
	wrap(region, name, function(set)
		return function(self, value) return set(self, asNumber(value, name)) end
	end)
end
wrap(region, "SetSize", function(set)
	return function(self, width, height) return set(self, asNumber(width, "SetSize"), asNumber(height, "SetSize")) end
end)

local function resolveSize(widget)
	local record = records[widget]
	local seen = record and record.sizeSeen
	if not seen then return end
	local width, height = ui.size(widget)
	if width ~= seen[1] or height ~= seen[2] then
		record.sizeSeen = { width, height }
		ui.run(widget, "OnSizeChanged", width, height)
	end
end
for _, name in ipairs({ "GetWidth", "GetHeight", "GetSize", "GetRect" }) do
	wrap(region, name, function(get)
		return function(self)
			resolveSize(self)
			return get(self)
		end
	end)
end

-- Scripts, frames and events ----------------------------------------------------------------------------------------
-- Runs a script of a widget and its hooks, as the client does: for a test that wants the script and not the gesture
-- (Mock.Click, Mock.Hover, Mock.Key of the kit ask that the player could do it).
Mock.RunScript = ui.run
Mock.frames = ui.frames

local listeners = Mock.Listeners
-- How many frames are registered for an event.
function Mock.Listeners(event) return (listeners(event)) end

-- Every event with a frame registered for it: name -> how many (what a function switched off leaves behind, M23).
function Mock.AllEvents()
	local out = {}
	for _, frame in ipairs(ui.frames) do
		for event, on in pairs(records[frame].events) do
			if on then out[event] = (out[event] or 0) + 1 end
		end
	end
	return out
end

-- The named frames that are visible now, sorted: what a function switched off must not leave on the screen (M23.4).
function Mock.VisibleFrames()
	local out = {}
	for _, frame in ipairs(ui.frames) do
		local name = records[frame].name
		if name and ui.visible(frame) then out[#out + 1] = name end
	end
	table.sort(out)
	return out
end

-- OnUpdate of the visible frames, without time going by (Mock.Advance moves both).
local updaters, listed = {}, {}
ui.watchers[#ui.watchers + 1] = function(record, name)
	if name == "OnUpdate" and not listed[record] then
		listed[record] = true
		updaters[#updaters + 1] = record.object
	end
end
function Mock.RunOnUpdate(elapsed)
	for _, widget in ipairs({ unpack(updaters) }) do
		if ui.has(widget, "OnUpdate") and ui.visible(widget) then ui.run(widget, "OnUpdate", elapsed) end
	end
end

-- Animation groups, in the order they were made.
Mock.animGroups = {}
for _, kind in ipairs({ ui.Region, ui.Frame }) do
	wrap(kind.methods, "CreateAnimationGroup", function(create)
		return function(self, ...)
			local group = create(self, ...)
			Mock.animGroups[#Mock.animGroups + 1] = group
			return group
		end
	end)
end

-- With Mock.holdAnimations = true, the end of an animation started from then on never comes by itself (the interface
-- hidden with Alt-Z, a cinematic; or a test that looks at it while it plays): it goes on playing until
-- Mock.FinishAnimations or Stop.
Mock.holdAnimations = false
wrap(ui.kinds.AnimationGroup.methods, "Play", function(play)
	return function(self)
		play(self)
		if Mock.holdAnimations then records[self].time = -math.huge end
	end
end)

-- The script a widget was given, nil without one: for any widget, also one of a type that has no such script.
function Mock.Script(widget, name)
	local scripts = records[widget].scripts
	return scripts and scripts[name]
end

-- Takes a method out of every widget, as a client that has not got it: Mock.RemoveMethod("CreateLine") in a setup.
function Mock.RemoveMethod(name)
	for kind, what in pairs(ui.kinds) do
		what.methods[name] = nil
		Mock.MayAsk(kind .. "." .. name)
	end
end

-- The mouse and the keyboard ----------------------------------------------------------------------------------------
-- The pointer in points of UIParent; a test moves it by writing Mock.cursor.
Mock.cursor = { x = 0, y = 0 }
function GetCursorPosition()
	local scale = records[UIParent].scale or 1
	return Mock.cursor.x * scale, Mock.cursor.y * scale
end

-- The modifier keys that are held: a test writes Mock.modifiers.shift, .ctrl, .alt.
Mock.modifiers = {}
function IsShiftKeyDown() return Mock.modifiers.shift == true end
function IsControlKeyDown() return Mock.modifiers.ctrl == true end
function IsAltKeyDown() return Mock.modifiers.alt == true end

Mock.mouseOver = nil
function region.IsMouseOver(self)
	ui.rec(self, "IsMouseOver")
	return Mock.mouseOver == self
end

-- SetPropagateKeyboardInput in combat lockdown is refused by the client: counted in Mock.blocked.
Mock.blocked = 0
function ui.Frame.methods.SetPropagateKeyboardInput(self, value)
	local record = ui.rec(self, "SetPropagateKeyboardInput")
	if InCombatLockdown() then
		Mock.blocked = Mock.blocked + 1
		error("SetPropagateKeyboardInput: blocked in combat", 2)
	end
	record.propagate = value and true or false
end

-- A key pressed on a frame: true when it reaches the game (the frame did not take it).
function Mock.PressKey(frame, key)
	local record = records[frame]
	if not (record.keyboard and ui.visible(frame)) then return true end
	ui.run(frame, "OnKeyDown", key)
	return record.propagate == true
end

-- Escape, as the client does it (azeroth-kit client-facts I8, seen in the game): every frame named in UISpecialFrames
-- that is shown is hidden at once. Then `after` seconds pass (0.1). Returns how many were hidden.
function Mock.PressEscape(after)
	local found = 0
	for _, name in ipairs(UISpecialFrames) do
		local frame = rawget(_G, name)
		if frame and records[frame] and records[frame].shown then
			frame:Hide()
			found = found + 1
		end
	end
	Mock.Advance(after or 0.1)
	return found
end

-- The player writes `text` in place of what the box holds.
function Mock.TypeInto(edit, text)
	local record = records[edit]
	if text == "" then
		if record.text == "" then return end
		record.text, record.cursor = "x", 1
		ui.backspace(record)
	else
		record.text, record.cursor = "", 0
		ui.insert(record, text)
	end
end
-- Mock.keyboardFocus: the edit box that has the keyboard, nil without one.
setmetatable(Mock, { __index = function(_, key)
	if key == "keyboardFocus" then return ui.focus and ui.focus.object or nil end
end })

-- A frame that is being moved, or sized from a corner: the client has no question for it.
function Mock.Moving(frame)
	local moving = ui.moving
	return moving ~= nil and moving.record == records[frame] and not moving.size
end
function Mock.Sizing(frame)
	local moving = ui.moving
	return moving ~= nil and moving.record == records[frame] and moving.size or nil
end

-- Getters the client has and the kit does not --------------------------------------------------------------------------
function ui.kinds.TextureBase.methods.GetTexCoord(self)
	local cut = ui.rec(self, "GetTexCoord").look.texCoord
	if cut then return unpack(cut) end
	return 0, 1, 0, 1
end
function ui.kinds.TextureBase.methods.IsSnappingToPixelGrid(self)
	return ui.rec(self, "IsSnappingToPixelGrid").look.snapToPixelGrid ~= false
end
local lines = ui.kinds.Line.methods
local function ending(name, field)
	return function(self)
		local point = ui.rec(self, name).look[field]
		if point then return unpack(point) end
	end
end
lines.GetStartPoint, lines.GetEndPoint = ending("GetStartPoint", "startPoint"), ending("GetEndPoint", "endPoint")
function lines.GetThickness(self) return ui.rec(self, "GetThickness").look.thickness end
function ui.Region.methods.GetDrawLayer(self)
	local look = ui.rec(self, "GetDrawLayer").look
	return look.layer, look.sublevel or 0
end
function ui.Frame.methods.IsMouseWheelEnabled(self) return ui.rec(self, "IsMouseWheelEnabled").wheel or false end
function ui.Frame.methods.GetHitRectInsets(self)
	local insets = ui.rec(self, "GetHitRectInsets").look.hitInsets
	if insets then return unpack(insets) end
	return 0, 0, 0, 0
end

-- Methods the client has and the kit does not ------------------------------------------------------------------------
Mock.AddMethod("Object", "IsObjectType", function(self, name) return ui.isa(records[self].kind, name) end)
Mock.AddMethod("Button", "LockHighlight", function(self) records[self].look.highlightLocked = true end)
Mock.AddMethod("Button", "UnlockHighlight", function(self) records[self].look.highlightLocked = false end)
ui.keep(ui.kinds.TextureBase, "SetVertTile", "vertTile", ui.check.flag)

-- Reading and changing widgets where the client has no question ------------------------------------------------------
-- What was given last: nil when nothing was (GetAlpha and GetWidth would answer 1 and the measured width).
function Mock.Alpha(frame) return records[frame].alpha or 1 end
function Mock.IsShown(frame) return records[frame].shown end
function Mock.GivenWidth(widget) return records[widget].width end

-- What a texture is filled with: the file, or the colour { r, g, b, a } of SetColorTexture; nil with neither.
function Mock.Fill(texture)
	local look = records[texture].look
	return look.texture or look.color
end

-- The frames and then the regions of a widget.
function Mock.Parts(widget)
	local out = {}
	if ui.is(widget, "Frame") then
		out = { widget:GetChildren() }
		for _, part in ipairs({ widget:GetRegions() }) do out[#out + 1] = part end
	end
	return out
end

-- Forgets what a widget was told (Mock.Look(widget)[name]), so that a test sees it told again.
function Mock.Forget(widget, name) records[widget].look[name] = nil end

-- The template CreateFrame made a frame from, nil without one.
local createFrame = CreateFrame
function CreateFrame(kind, name, parent, template, id)
	local frame = createFrame(kind, name, parent, template, id)
	if template and template ~= "" then records[frame].template = template end
	return frame
end
function Mock.Template(frame) return records[frame].template end

-- The clicks a button was registered for, as given (the kit keeps them lower case).
local buttons = ui.kinds.Button.methods
wrap(buttons, "RegisterForClicks", function(register)
	return function(self, ...)
		register(self, ...)
		records[self].look.clicksGiven = { ... }
	end
end)

-- Allocation budgets: what a test counts must be the addon's, not the mock's, so a setter that makes a table at each
-- call is replaced on every type of widget that has it.
function Mock.Override(method, fn)
	for _, kind in pairs(ui.kinds) do
		if kind.methods[method] then kind.methods[method] = fn end
	end
end

-- Show, Hide and SetShown of the kit walk every descendant up to the screen and make a table of children at each; a
-- status bar's SetMinMaxValues and a texture's SetAlpha make one too. These give the same answers without that: only the
-- frames are walked (a texture or a text has no children and no script), and only where what is seen changes.
function Mock.QuietWidgets()
	local function sync(widget, record, above)
		local now = above and record.shown
		if now == record.reported then return end
		local children = record.children
		for i = 1, #children do
			local child = records[children[i]]
			if child.children then sync(children[i], child, now) end
		end
		record.reported = now
		if not now then
			for i = 1, #ui.hidden do ui.hidden[i](record) end
		end
		local script = now and "OnShow" or "OnHide"
		if ui.has(widget, script) then ui.run(widget, script) end
	end
	local function set(self, value)
		local record = records[self]
		if record.shown == value then return end
		record.shown = value
		if not record.children then return end
		local parent = record.parent
		sync(self, record, not parent or ui.visible(parent))
	end
	Mock.Override("Show", function(self) set(self, true) end)
	Mock.Override("Hide", function(self) set(self, false) end)
	Mock.Override("SetShown", function(self, value) set(self, value and true or false) end)
	local bar = ui.kinds.StatusBar.methods
	local setLimits = bar.SetMinMaxValues
	function bar.SetMinMaxValues(self, low, high)
		local record = records[self]
		local limits = record.look.limits
		if not limits or issecretvalue(low) or issecretvalue(high) or record.value == nil then return setLimits(self, low, high) end
		limits[1], limits[2] = low, high
		record.minimum, record.maximum = low, high
	end
	local alpha = ui.Region.methods.SetAlpha
	function ui.kinds.TextureBase.methods.SetAlpha(self, value)
		alpha(self, value)
		local record = records[self]
		local colour = record.look.vertexColor
		if colour then colour[4] = record.alpha end
	end
	-- The setters a plate is drawn with, without the checks of the kit: the field is written.
	local function plain(field)
		return function(self, value) records[self].look[field] = value end
	end
	Mock.Override("SetText", function(self, value) records[self].text = value end)
	Mock.Override("SetTexture", plain("texture"))
	Mock.Override("SetVertexColor", Mock.QuietColour("vertexColor"))
	Mock.Override("SetColorTexture", Mock.QuietColour("color"))
	Mock.Override("SetTextColor", Mock.QuietColour("textColor"))
	Mock.Override("SetTexCoord", Mock.QuietTexCoord)
	Mock.Override("SetPoint", Mock.QuietPoint)
	Mock.Override("SetAlpha", function(self, value) records[self].alpha = value end)
	Mock.Override("SetWidth", function(self, value) records[self].width = value end)
	Mock.Override("SetHeight", function(self, value) records[self].height = value end)
	Mock.Override("SetSize", function(self, width, height)
		local record = records[self]
		record.width, record.height = width, height
	end)
end

-- A colour written into its place: name is the field of Mock.Look.
function Mock.QuietColour(name)
	return function(self, r, g, b, a)
		local look = records[self].look
		local c = look[name]
		if not c then
			c = {}
			look[name] = c
		end
		c[1], c[2], c[3], c[4] = r, g, b, a or 1
	end
end

function Mock.QuietTexCoord(self, a, b, c, d)
	local look = records[self].look
	local t = look.texCoord
	if not t then
		t = {}
		look.texCoord = t
	end
	t[1], t[2], t[3], t[4] = a, b, c, d
end

-- A point set again is written into its place.
function Mock.QuietPoint(self, point, relativeTo, relativePoint, x, y)
	if type(relativeTo) == "number" then relativeTo, relativePoint, x, y = nil, nil, relativeTo, relativePoint end
	local record = records[self]
	local points = record.points
	local at = #points + 1
	for i = 1, #points do
		if points[i].point == point then at = i break end
	end
	local p = points[at]
	if not p then
		p = {}
		points[at] = p
	end
	p.point, p.to, p.toPoint, p.x, p.y = point, relativeTo or record.parent, relativePoint or point, x or 0, y or 0
end

-- Files, fonts and texts --------------------------------------------------------------------------------------------
-- Files that the client does not have: path or fileID -> true (the kit's own table, Mock.MissingFile).
Mock.missingTextures, Mock.missingFonts = ui.missing, ui.missing

-- STANDARD_TEXT_FONT and UNIT_NAME_FONT (interface globals, not in the dump) are the files of the client's language, as
-- the live clients' Fonts.xml gives them (M19.2, set again by the harness after the setups); which files a client of
-- another language has is probe P18.
Mock.CLIENT_FONTS = {
	ruRU = { "Fonts\\FRIZQT___CYR.TTF", "Fonts\\FRIZQT___CYR.TTF" },
	koKR = { "Fonts\\2002.TTF", "Fonts\\2002B.TTF" },
	zhCN = { "Fonts\\ARKai_T.ttf", "Fonts\\ARKai_C.ttf" },
	zhTW = { "Fonts\\blei00d.TTF", "Fonts\\bHEI01B.TTF" },
}
function Mock.ApplyClientFonts()
	local own = Mock.CLIENT_FONTS[Mock.player and Mock.player.locale or ""]
	STANDARD_TEXT_FONT = own and own[1] or "Fonts\\FRIZQT__.TTF"
	UNIT_NAME_FONT = own and own[2] or "Fonts\\FRIZQT__.TTF"
end

-- A width the tests reckon with (SPEC-08 LOC-10): 6 pt a character, 12 for a wide one (han, kana, hangul and the other
-- East Asian Wide or Fullwidth characters of Unicode), whatever the font. What a widget measures is the kit's.
local WIDE = { { 0x1100, 0x115F }, { 0x2E80, 0x303E }, { 0x3041, 0x33FF }, { 0x3400, 0x4DBF }, { 0x4E00, 0x9FFF },
	{ 0xA000, 0xA4CF }, { 0xA960, 0xA97F }, { 0xAC00, 0xD7A3 }, { 0xF900, 0xFAFF }, { 0xFE30, 0xFE4F },
	{ 0xFF00, 0xFF60 }, { 0xFFE0, 0xFFE6 }, { 0x20000, 0x3FFFD } }
local function wide(code)
	for _, range in ipairs(WIDE) do
		if code >= range[1] and code <= range[2] then return true end
	end
	return false
end
function Mock.TextWidth(text)
	local width = 0
	for char in text:gmatch("[%z\1-\127\192-\247][\128-\191]*") do
		local b1, b2, b3, b4 = char:byte(1, 4)
		local code = b1
		if b1 >= 240 then
			code = (b1 - 240) * 262144 + ((b2 or 128) - 128) * 4096 + ((b3 or 128) - 128) * 64 + ((b4 or 128) - 128)
		elseif b1 >= 224 then
			code = (b1 - 224) * 4096 + ((b2 or 128) - 128) * 64 + ((b3 or 128) - 128)
		elseif b1 >= 192 then
			code = (b1 - 192) * 64 + ((b2 or 128) - 128)
		end
		width = width + (wide(code) and 12 or 6)
	end
	return width
end

local texts = ui.kinds.FontString.methods

-- The real advance widths of the addon's own fonts (21_font_metrics.lua), nil for the game's.
local function realWidth(record, text)
	local font = Mock.realWidths and ui.fontValue(record, "font")
	return font and Mock.FontWidth(font[1], font[2], text) or nil
end

-- What our tests reckon a text takes: the real widths, or the flat model. nil for a secret, which the kit answers with a
-- secret of its own.
local function modelWidth(record)
	local text = record.text
	if text == nil then return 0 end
	if issecretvalue(text) then return nil end
	text = tostring(text)
	local real = realWidth(record, text)
	if real then return real end
	if not text:find("[\128-\255]") then return #text * 6 end
	return Mock.TextWidth(text)
end

for _, name in ipairs({ "GetStringWidth", "GetUnboundedStringWidth" }) do
	wrap(texts, name, function(measure)
		return function(self)
			local width = modelWidth(ui.rec(self, name))
			if width then return width end
			return measure(self)
		end
	end)
end

-- A text without a width of its own is as wide as its text, as in the client: the same model as GetStringWidth.
wrap(ui.Frame.methods, "CreateFontString", function(create)
	return function(self, ...)
		local text = create(self, ...)
		local record = records[text]
		local natural = record.natural
		record.natural = function(of, room)
			local width, height = natural(of, room)
			return modelWidth(of) or width, height
		end
		return text
	end
end)

-- The height of a text: 12 points; with Mock.wrapText = true (a test of a layout) it breaks in the width set on its
-- FontString, between words and between the characters of a script that has no spaces, and takes for each line the line
-- height of Outfit (about 1.26 times the size, as News.METRICS).
local LINE = { [9] = 11, [10] = 13, [11] = 14, [12] = 15, [13] = 16, [14] = 18, [15] = 20, [16] = 20, [21] = 27, [28] = 35 }
local function isWide(char)
	local b1 = char:byte(1)
	return b1 >= 227 and b1 <= 237   -- the blocks of kana, Han and Hangul in UTF-8 (U+3000-U+D7FF)
end
local function pieces(text)   -- the words, a wide character alone; each with the space that follows it
	local out = {}
	for word, space in text:gmatch("(%S*)(%s*)") do
		if word ~= "" or space ~= "" then
			local run = ""
			for char in word:gmatch("[%z\1-\127\192-\247][\128-\191]*") do
				if isWide(char) then
					if run ~= "" then out[#out + 1] = run; run = "" end
					out[#out + 1] = char
				else
					run = run .. char
				end
			end
			out[#out + 1] = run .. space
		end
	end
	return out
end
wrap(texts, "GetStringHeight", function(measure)
	return function(self)
		local record = records[self]
		local text, room = record and record.text, record and record.width
		if issecretvalue(text) then return measure(self) end
		if not Mock.wrapText or type(text) ~= "string" or not room or room <= 0 then
			ui.rec(self, "GetStringHeight")
			return 12
		end
		local font = ui.fontValue(record, "font")
		local size = font and font[2] or 12
		local height = LINE[size] or math.ceil(size * 1.26)
		if text == "" then return 0 end
		local function widthOf(piece) return realWidth(record, piece) or Mock.TextWidth(piece) end
		local lines, used = 1, 0
		for _, piece in ipairs(pieces(text)) do
			local width = widthOf((piece:gsub("%s+$", "")))
			if used > 0 and used + width > room then lines, used = lines + 1, 0 end
			used = used + widthOf(piece)
			while used > room do lines, used = lines + 1, used - room end   -- a word wider than the room breaks
		end
		return lines * height
	end
end)

-- The chat frames: a line goes to Mock.output too, like that of print().
wrap(ui.kinds.ScrollingMessageFrame.methods, "AddMessage", function(add)
	return function(self, text, ...)
		add(self, text, ...)
		W.output[#W.output + 1] = tostring(text)
	end
end)

-- The tooltip: its title and lines ("" for a title when SetText gave none).
local tooltips = ui.kinds.GameTooltip.methods
wrap(tooltips, "SetText", function(set)
	return function(self, ...)
		set(self, ...)
		records[self].titled = records[self].lines
	end
end)
function Mock.TooltipLines(tooltip)
	local record = records[tooltip or GameTooltip]
	local out = {}
	if record.titled ~= record.lines then out[1] = "" end
	for _, line in ipairs(record.lines or {}) do
		out[#out + 1] = line.right and (line.left .. " " .. line.right) or line.left
	end
	return out
end
