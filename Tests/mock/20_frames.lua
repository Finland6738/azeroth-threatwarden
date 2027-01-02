-- Adapted from Azeroth Accord (Tests/mock/20_frames.lua), same owner, GPL-3.0 (ADR 0012).
-- Mock client, part 4: frames, widgets, events, scripts, the chat frame, tooltips and slash commands.
--
-- Imitates: CreateFrame and the widget methods the libraries and the addon use, RegisterEvent / RegisterUnitEvent /
-- SetScript / Show / Hide, UIParent, Minimap, GameTooltip, DEFAULT_CHAT_FRAME, SlashCmdList, CreateFont,
-- UISpecialFrames, stateful text, colour, font and focus methods, edit boxes and inert animation groups.
-- Dump: CreateFrame, CreateFont and GetCurrentKeyBoardFocus are in `globals`; the widget methods in the systems of
-- ../WoW-Addons/docs/api/UI-Widgets-Frames/; the event names come from api.json when it is next to the repository
-- (Mock.validEvents), otherwise every event name is accepted. UIParent, Minimap, GameTooltip, DEFAULT_CHAT_FRAME,
-- SlashCmdList, hash_SlashCmdList and UISpecialFrames are the client's interface code, not in the dump.
--
-- Widgets are one generic object: stateful where tests care (shown, parent, scripts, events, text, points, size),
-- inert otherwise. A method the mock does not have is nil, so calling it raises "attempt to call method ... (a nil
-- value)": add the method (and check it in the dump) instead of working around it in the addon.
local Mock, H = ...
local W = Mock.world

-- When Python found the dump, the harness gives the list of valid event names: RegisterEvent and Mock.Fire reject
-- anything else, as the client does ("Attempt to register unknown event").
local validEvents = H.validEvents
Mock.validEvents = validEvents

local frames = {}                  -- creation order, for event dispatch and OnUpdate
Mock.frames = frames

local Widget = {}
Widget.__index = Widget

local function newWidget(objectType, name, parent)
	local w = setmetatable({
		_type = objectType, _name = name, _parent = parent, _shown = true, _alpha = 1, _scale = 1,
		_scripts = {}, _hooks = {}, _events = {}, _unitEvents = {}, _points = {}, _children = {}, _regions = {},
		_width = 0, _height = 0, _level = (parent and parent._level or 0) + 1, _strata = "MEDIUM", _text = "", _enabled = true,
	}, Widget)
	if parent and parent._children then
		parent._children[#parent._children + 1] = w
	end
	return w
end

local OBJECT_TYPES = {
	Frame = true, Button = true, CheckButton = true, EditBox = true, ScrollFrame = true, Slider = true, StatusBar = true,
	GameTooltip = true, Cooldown = true, MessageFrame = true, ScrollingMessageFrame = true, SimpleHTML = true,
	Minimap = true, Texture = true, FontString = true, Line = true,
}

function Widget:GetName() return self._name end
function Widget:GetObjectType() return self._type end
function Widget:IsObjectType(t) return self._type == t or (t == "Frame" and self._type ~= "Texture" and self._type ~= "FontString") end
function Widget:GetParent() return self._parent end
function Widget:SetParent(p)
	local old = self._parent
	if old and old._children and old ~= p then
		for i, child in ipairs(old._children) do
			if child == self then table.remove(old._children, i) break end
		end
	end
	self._parent = p
	if p and p._children and old ~= p then p._children[#p._children + 1] = self end
end

function Widget:Show()
	if not self._shown then
		self._shown = true
		if self._scripts.OnShow then Mock.safecall(self._scripts.OnShow, self) end
	end
end
function Widget:Hide()
	if self._shown then
		self._shown = false
		if self._scripts.OnHide then Mock.safecall(self._scripts.OnHide, self) end
	end
end
function Widget:SetShown(shown) if shown then self:Show() else self:Hide() end end
function Widget:IsShown() return self._shown end
function Widget:IsVisible()
	local w = self
	while w do
		if not w._shown then return false end
		w = w._parent
	end
	return true
end

-- Sizes as the client takes them: a value that is not a number is refused with the client's message (a numeric string is
-- read as its number). A new size is "pending" until the frame's layout is resolved: reading the size (GetWidth,
-- GetHeight, GetSize, GetRect) resolves it at once and runs OnSizeChanged inside the read, as the client does, so a
-- handler can run in the middle of the code that asked for the width.
local function checkSize(v, method, usage)
	local n = tonumber(v)
	if n == nil then error("bad argument #1 to '" .. method .. "' (Usage: self:" .. method .. "(" .. usage .. "))", 3) end
	return n
end
local function resize(w, width, height)
	if width == w._width and height == w._height then return end
	w._width, w._height = width, height
	if w._scripts.OnSizeChanged or w._hooks.OnSizeChanged then w._sizePending = true end
end
local function resolveSize(w)
	if w._sizePending then
		w._sizePending = nil
		Mock.RunScript(w, "OnSizeChanged", w._width, w._height)
	end
end
function Widget:SetSize(w, h)
	resize(self, checkSize(w, "SetSize", "x, y"), checkSize(h, "SetSize", "x, y"))
end
function Widget:SetWidth(w) resize(self, checkSize(w, "SetWidth", "width"), self._height) end
function Widget:SetHeight(h) resize(self, self._width, checkSize(h, "SetHeight", "height")) end
function Widget:GetSize() resolveSize(self) return self._width, self._height end
function Widget:GetWidth() resolveSize(self) return self._width end
function Widget:GetHeight() resolveSize(self) return self._height end
function Widget:SetAlpha(a) self._alpha = a end
function Widget:GetAlpha() return self._alpha end
function Widget:GetEffectiveAlpha() return self._alpha end
function Widget:SetScale(s) self._scale = s end
function Widget:GetScale() return self._scale end
function Widget:GetEffectiveScale() return self._scale end
function Widget:SetFrameStrata(s) self._strata = s end
function Widget:GetFrameStrata() return self._strata end
function Widget:SetFrameLevel(l) self._level = l end
function Widget:GetFrameLevel() return self._level end
function Widget:SetID(id) self._id = id end
function Widget:GetID() return self._id or 0 end

function Widget:SetPoint(point, relativeTo, relativePoint, x, y)
	if type(relativeTo) == "number" then relativeTo, relativePoint, x, y = nil, nil, relativeTo, relativePoint end
	-- as the client: a point set again replaces the one set before, it is not a second one
	local at = #self._points + 1
	for i = 1, #self._points do
		if self._points[i][1] == point then at = i break end
	end
	self._points[at] = { point, relativeTo or self._parent, relativePoint or point, x or 0, y or 0 }
end
function Widget:ClearAllPoints() for i = #self._points, 1, -1 do self._points[i] = nil end end
function Widget:GetNumPoints() return #self._points end
function Widget:GetPoint(i)
	local p = self._points[i or 1]
	if p then return p[1], p[2], p[3], p[4], p[5] end
end
function Widget:SetAllPoints(rel) self:ClearAllPoints(); self:SetPoint("TOPLEFT", rel); self:SetPoint("BOTTOMRIGHT", rel) end
function Widget:GetCenter() return 512, 384 end
function Widget:GetLeft() return 0 end
function Widget:GetRight() return self._width end
function Widget:GetTop() return self._height end
function Widget:GetBottom() return 0 end
function Widget:GetRect() resolveSize(self) return 0, 0, self._width, self._height end

-- Frames that ever had an OnUpdate script, in creation order: the tick walks these instead of every frame.
local updaters = {}
local function trackUpdater(w)
	if w._seq and not w._updater then
		w._updater = true
		local at = #updaters + 1
		while at > 1 and updaters[at - 1]._seq > w._seq do updaters[at] = updaters[at - 1]; at = at - 1 end
		updaters[at] = w
	end
end

function Widget:SetScript(name, fn)
	self._scripts[name] = fn
	if name == "OnUpdate" then trackUpdater(self) end
end
function Widget:GetScript(name) return self._scripts[name] end
function Widget:HasScript() return true end
function Widget:HookScript(name, fn)
	local hooks = self._hooks[name] or {}
	self._hooks[name] = hooks
	hooks[#hooks + 1] = fn
	if name == "OnUpdate" then trackUpdater(self) end
end

-- Events. Order of dispatch is frame creation order.
local function checkEvent(event, where)
	if type(event) ~= "string" then error(where .. ": bad argument #1 (string expected)", 3) end
	if validEvents and not validEvents[event] then
		error(where .. ': Attempt to register unknown event "' .. event .. '"', 3)
	end
end
function Widget:RegisterEvent(event)
	checkEvent(event, "Frame:RegisterEvent()")
	self._events[event], self._unitEvents[event] = true, nil
end
-- The event reaches the frame only when its first argument is one of the units.
function Widget:RegisterUnitEvent(event, ...)
	checkEvent(event, "Frame:RegisterUnitEvent()")
	local units = {}
	for i = 1, select("#", ...) do units[(select(i, ...))] = true end
	self._events[event], self._unitEvents[event] = true, units
end
function Widget:UnregisterEvent(event) self._events[event], self._unitEvents[event] = nil, nil end
function Widget:UnregisterAllEvents() self._events, self._unitEvents = {}, {} end
function Widget:RegisterAllEvents() self._allEvents = true end
function Widget:IsEventRegistered(event) return self._events[event] == true or self._allEvents == true end

local function runScript(widget, name, ...)
	local fn = widget._scripts[name]
	if fn then Mock.safecall(fn, widget, ...) end
	local hooks = widget._hooks[name]
	if hooks then
		for _, hook in ipairs({ unpack(hooks) }) do Mock.safecall(hook, widget, ...) end
	end
end
Mock.RunScript = runScript

-- Fires a game event on every frame registered for it, in creation order. Checks the name against the dump.
function Mock.Fire(event, ...)
	if validEvents and not validEvents[event] then
		error('Mock.Fire: "' .. tostring(event) .. '" is not an event of the Forever client (dump)', 2)
	end
	for _, frame in ipairs({ unpack(frames) }) do
		if frame._events[event] or frame._allEvents then
			local units = frame._unitEvents[event]
			local first = ...
			if not units or (type(first) == "string" and not issecretvalue(first) and units[first]) then
				runScript(frame, "OnEvent", event, ...)
			end
		end
	end
end

-- How many frames are registered for an event (for the tests of what a part switched off must not do).
function Mock.Listeners(event)
	local n = 0
	for _, frame in ipairs(frames) do
		if frame._events[event] then n = n + 1 end
	end
	return n
end

-- Every event with a frame registered for it: name -> how many (what a function switched off leaves behind, M23).
function Mock.AllEvents()
	local out = {}
	for _, frame in ipairs(frames) do
		for event, on in pairs(frame._events) do
			if on then out[event] = (out[event] or 0) + 1 end
		end
	end
	return out
end

-- The named frames that are visible now (their parents shown too), sorted: what a function switched off must not leave on
-- the screen (M23.4). Textures and font strings have no name worth looking at and are left out.
function Mock.VisibleFrames()
	local out = {}
	for _, frame in ipairs(frames) do
		local name = frame._name
		if name and frame._type ~= "Texture" and frame._type ~= "FontString" and frame:IsVisible() then out[#out + 1] = name end
	end
	table.sort(out)
	return out
end

-- Mouse and widget behaviour used by tests.
function Widget:EnableMouse(v) self._mouse = v end
function Widget:IsMouseEnabled() return self._mouse == true end
function Widget:EnableMouseWheel(v) self._wheel = v and true or false end
function Widget:IsMouseWheelEnabled() return self._wheel == true end
function Widget:SetThumbTexture(t) self._thumbTexture = self._thumbTexture or newWidget("Texture", nil, self); self._thumbTexture._texture = t end
function Widget:GetThumbTexture() self._thumbTexture = self._thumbTexture or newWidget("Texture", nil, self); return self._thumbTexture end
function Widget:Click(button)
	if self._enabled then runScript(self, "OnClick", button or "LeftButton", false) end
end
function Widget:Enable() self._enabled = true end
function Widget:Disable() self._enabled = false end
function Widget:IsEnabled() return self._enabled end
function Widget:SetEnabled(v) self._enabled = v and true or false end
-- A secret may be shown by a widget (the client allows it, P3b): the mock keeps it without looking into it.
function Widget:SetText(t)
	if t == nil then t = "" end
	local changed = not rawequal(self._text, t)
	self._text = t
	if changed and self._type == "EditBox" and self._scripts.OnTextChanged then
		Mock.safecall(self._scripts.OnTextChanged, self, false)
	end
end
function Widget:GetText() return self._text end
-- The width of a text in the mock (SPEC-08 LOC-10): 6 pt a character, 12 for a wide one (han, kana, hangul and the
-- other East Asian Wide or Fullwidth characters of Unicode), whatever the font.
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
local function widthOf(self, text)
	if Mock.realWidths and type(text) == "string" then
		-- the real advance widths of the addon's own fonts (Tests/mock/21_font_metrics.lua); the game's keep the flat model
		local font = self._font or (self._fontObject and self._fontObject._font)
		local real = font and Mock.FontWidth(font[1], font[2], text)
		if real then return real end
	end
	if type(text) ~= "string" or not text:find("[\128-\255]") then return #text * 6 end   -- a secret raises, as before
	return Mock.TextWidth(text)
end
function Widget:GetStringWidth() return widthOf(self, self._text or "") end

-- The height of a text: 12 points, as ever; with Mock.wrapText = true (a test of a layout) the text breaks in the width of its
-- FontString, between words and between the characters of a script that has no spaces, and takes a line height for each line.
-- The line heights are the nominal ones of Outfit (about 1.26 times the size), the ones of News.METRICS.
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
function Widget:GetStringHeight()
	local text, room = self._text, self._width
	if not Mock.wrapText or type(text) ~= "string" or not room or room <= 0 then return 12 end
	local font = self._font or (self._fontObject and self._fontObject._font)
	local size = font and font[2] or 12
	local height = LINE[size] or math.ceil(size * 1.26)
	if text == "" then return 0 end
	local lines, used = 1, 0
	for _, piece in ipairs(pieces(text)) do
		local width = widthOf(self, (piece:gsub("%s+$", "")))
		if used > 0 and used + width > room then lines, used = lines + 1, 0 end
		used = used + widthOf(self, piece)
		while used > room do lines, used = lines + 1, used - room end   -- a word wider than the room breaks
	end
	return lines * height
end
function Widget:GetFontString() return self._fontString end
function Widget:SetNormalFontObject() end
function Widget:SetChecked(v) self._checked = v and true or false end
function Widget:GetChecked() return self._checked == true end
function Widget:SetValue(v) self._value = v end
function Widget:GetValue() return self._value or 0 end
function Widget:SetMinMaxValues(a, b) self._min, self._max = a, b end
function Widget:GetMinMaxValues() return self._min or 0, self._max or 1 end
-- SetTexture answers false for a file the client cannot load (Mock.missingTextures[path or fileID] = true).
function Widget:SetTexture(t)
	if t ~= nil and Mock.missingTextures[t] then self._texture = nil return false end
	self._texture = t
	return true
end
function Widget:GetTexture() return self._texture end
function Widget:SetColorTexture(r, g, b, a) self._texture = { r, g, b, a } end
for _, state in ipairs({ "Normal", "Highlight", "Pushed", "Disabled" }) do
	local key = "_" .. state:lower() .. "Texture"
	Widget["Set" .. state .. "Texture"] = function(self, t)
		local tex = self[key] or newWidget("Texture", nil, self)
		tex._texture = t
		self[key] = tex
	end
	Widget["Get" .. state .. "Texture"] = function(self)
		self[key] = self[key] or newWidget("Texture", nil, self)
		return self[key]
	end
end

function Widget:CreateTexture(name, layer, _, sublevel)
	local t = newWidget("Texture", name, self)
	t._layer, t._sublevel = layer, sublevel or 0   -- the draw layer and its sublevel (-8 to 7), as the client
	self._regions[#self._regions + 1] = t
	if name then _G[name] = t end
	return t
end
function Widget:CreateFontString(name, layer, _, sublevel)
	local f = newWidget("FontString", name, self)
	f._layer, f._sublevel = layer, sublevel or 0
	self._regions[#self._regions + 1] = f
	if name then _G[name] = f end
	return f
end
function Widget:GetChildren() return unpack(self._children) end
function Widget:GetNumChildren() return #self._children end
function Widget:GetRegions() return unpack(self._regions) end
function Widget:GetNumRegions() return #self._regions end

-- Setters the addon and the libraries call that only matter to the renderer: accepted, forgotten.
for _, name in ipairs({
	"SetMovable", "SetResizable", "SetToplevel", "RegisterForDrag", "RegisterForClicks",
	"StartMoving", "StopMovingOrSizing", "SetUserPlaced", "Raise", "Lower", "SetFixedFrameStrata", "SetFixedFrameLevel",
	"SetMotionScriptsWhileDisabled", "SetJustifyV", "SetWordWrap", "SetShadowColor", "SetShadowOffset",
	"SetNonSpaceWrap", "SetMaxLines", "SetBlendMode", "SetDesaturated", "SetGradient",
	"SetMaskTexture", "SetRotation", "SetMaxLetters", "SetMultiLine", "SetNumeric", "SetOrientation", "SetValueStep",
	"SetObeyStepOnDrag", "SetStatusBarTexture", "SetStatusBarColor", "SetDisabledFontObject",
	"SetHighlightFontObject", "SetPushedTextOffset", "SetCheckedTexture", "SetDisabledCheckedTexture",
	"SetHighlightLocked", "LockHighlight", "UnlockHighlight", "SetMouseClickEnabled", "SetMouseMotionEnabled",
	"SetIgnoreParentScale", "SetIgnoreParentAlpha", "SetFlattensRenderLayers", "SetClipsChildren",
	"SetClampRectInsets", "SetTextInsets", "SetHorizTile", "SetVertTile", "SetDontSavePosition", "SetScrollChild",
	"SetHorizontalScroll", "SetSpacing", "SetResizeBounds",
}) do
	Widget[name] = function() end
end

-- Text, colour, font and focus state that tests look at.
function Widget:SetFontObject(font) self._fontObject = font end
function Widget:GetFontObject() return self._fontObject end
-- SetFont of a FontString or an EditBox, as the real client answered (azeroth-kit docs/client-facts.md, X2): `false`, and
-- the font it had is kept, for a file of an addon that no font object has had, although a font object draws that file
-- (X10). A file that is not there raises, as on a font object.
local function fontFileMissing(kind, path)
	error(("%s:SetFont(): Invalid font asset (%s): file not found"):format(kind, tostring(path)), 3)
end
function Widget:SetFont(path, size, flags)
	if Mock.missingFonts[path] then fontFileMissing("FontString", path) end
	if not Mock.objectFonts[path] and path:lower():gsub("/", "\\"):find("^interface\\addons\\") then return false end
	self._font = { path, size, flags }
	return true
end
function Widget:GetFont() if self._font then return self._font[1], self._font[2], self._font[3] end end
function Widget:SetJustifyH(j) self._justifyH = j end
function Widget:SetClampedToScreen(on) self._clamped = on and true or false end
function Widget:IsClampedToScreen() return self._clamped or false end
function Widget:SetTextColor(r, g, b, a) self._textColor = { r, g, b, a or 1 } end
function Widget:GetTextColor() local c = self._textColor or { 1, 1, 1, 1 }; return c[1], c[2], c[3], c[4] end
function Widget:SetHitRectInsets(l, r, t, b) self._hitInsets = { l, r, t, b } end
function Widget:GetHitRectInsets() local h = self._hitInsets or { 0, 0, 0, 0 }; return h[1], h[2], h[3], h[4] end
function Widget:SetTexCoord(...) self._texCoord = { ... } end
function Widget:SetVertexColor(r, g, b, a) self._vertex = { r, g, b, a or 1 } end
function Widget:GetVertexColor() local c = self._vertex or { 1, 1, 1, 1 }; return c[1], c[2], c[3], c[4] end
function Widget:SetAtlas(atlas) self._atlas = atlas end
function Widget:SetAutoFocus(v) self._autoFocus = v end

-- EditBox: SetText fires OnTextChanged(self, false) when the text changes; Mock.TypeInto simulates the player.
function Widget:HasFocus() return self._focused == true end
function Widget:SetFocus()
	if not self._focused then
		self._focused = true
		Mock.keyboardFocus = self
		runScript(self, "OnEditFocusGained")
	end
end
function Widget:ClearFocus()
	if self._focused then
		self._focused = false
		if Mock.keyboardFocus == self then Mock.keyboardFocus = nil end
		runScript(self, "OnEditFocusLost")
	end
end
function GetCurrentKeyBoardFocus() return Mock.keyboardFocus end
function Widget:HighlightText() self._highlighted = true end
function Widget:SetCursorPosition(n) self._cursor = n end
function Widget:GetCursorPosition() return self._cursor or 0 end

function Mock.TypeInto(edit, text)
	edit._text = text
	runScript(edit, "OnTextChanged", true)
end

-- Fonts: CreateFont(name) gives a font object that remembers SetFont (and answers nothing, below); Mock.missingFonts[path] = true
-- makes SetFont raise on a font object and on a FontString, as the client does for a file that is not there (X1).
Mock.missingFonts = {}
Mock.objectFonts = {}          -- the files a font object has had: a FontString takes those
Mock.missingTextures = {}      -- path or fileID -> true: Texture:SetTexture answers false
-- STANDARD_TEXT_FONT and UNIT_NAME_FONT (interface globals, not in the dump) are the files of the client's language, as
-- the live clients' Fonts.xml gives them (M19.2, set again by the harness after the setups); every other file loads
-- unless a test lists it in Mock.missingFonts (which files a client of another language has is probe P18).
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
STANDARD_TEXT_FONT, UNIT_NAME_FONT = "Fonts\\FRIZQT__.TTF", "Fonts\\FRIZQT__.TTF"
UISpecialFrames = {}
-- As the dump has it (api.json, SimpleFontAPI): the SetFont of a FONT OBJECT answers NOTHING, while that of a FontString
-- or an EditBox answers `success` (SimpleFontStringAPI, SimpleEditBoxAPI). The mock used to answer true for every
-- widget, which hid that testing the answer of an object fails in the client for every file, and then true for every
-- file of a FontString, which hid that the client refuses there a file of an addon that an object draws (both times the
-- owner's /atw debug: every font object in the game's font).
local function fontObjectSetFont(self, path, size, flags)
	if Mock.missingFonts[path] then fontFileMissing("Font", path) end
	Mock.objectFonts[path] = true
	self._font = { path, size, flags }
end
function CreateFont(name)
	local font = setmetatable({ _name = name, SetFont = fontObjectSetFont }, { __index = Widget })
	if name then _G[name] = font end
	return font
end

-- Animations (LibDBIcon fades its button; the theme's transitions come in M1.6): the groups and animations record what
-- the addon asked for and accept every other call. A group that is playing stays playing until Mock.FinishAnimations()
-- (or the test) finishes it, which runs its OnFinished script.
Mock.animGroups = {}
local animation = {}
animation.__index = function(self, key)
	if key:sub(1, 3) == "Set" then
		return function(me, ...) me._set[key:sub(4)] = { ... }; return me end
	elseif key:sub(1, 3) == "Get" then
		return function(me) local v = me._set[key:sub(4)]; if v then return unpack(v) end end
	end
	return function(me) return me end
end
local group = {}
group.__index = function(self, key)
	if group[key] then return group[key] end
	return function(me) return me end
end
function group:CreateAnimation(kind)
	local a = setmetatable({ _kind = kind, _set = {} }, animation)
	self._anims[#self._anims + 1] = a
	return a
end
function group:GetAnimations() return unpack(self._anims) end
function group:SetScript(name, fn) self._scripts[name] = fn end
function group:GetScript(name) return self._scripts[name] end
function group:HookScript(name, fn) self._scripts[name] = fn end
function group:Play(reverse)
	self._playing, self._reverse = true, reverse and true or false
	if self._scripts.OnPlay then self._scripts.OnPlay(self) end
end
function group:Stop() self._playing = false end
function group:Finish()
	if self._playing then
		self._playing = false
		if self._scripts.OnFinished then self._scripts.OnFinished(self) end
	end
end
function group:IsPlaying() return rawget(self, "_playing") == true end
function group:SetLooping(v) self._looping = v end
function group:GetLooping() return rawget(self, "_looping") or "NONE" end
function Widget:CreateAnimationGroup()
	local g = setmetatable({ _anims = {}, _scripts = {}, _parent = self }, group)
	Mock.animGroups[#Mock.animGroups + 1] = g
	return g
end
function Mock.FinishAnimations()
	for _, g in ipairs({ unpack(Mock.animGroups) }) do g:Finish() end
end

-- GameTooltip: records what the addon puts in it.
function Widget:SetOwner(owner, anchor) self._owner, self._anchor, self._lines = owner, anchor, {} end
function Widget:GetOwner() return self._owner end
function Widget:ClearLines() self._lines = {} end
function Widget:AddLine(text) self._lines = self._lines or {}; self._lines[#self._lines + 1] = text end
function Widget:AddDoubleLine(l, r) self:AddLine(l .. " " .. r) end
function Widget:NumLines() return self._lines and #self._lines or 0 end
function Widget:IsOwned(owner) return self._owner == owner end
-- Test helper: the tooltip's title and lines. SetText on a tooltip is its first line.
function Mock.TooltipLines(tooltip)
	tooltip = tooltip or GameTooltip
	local lines = { tooltip:GetText() }
	for _, line in ipairs(tooltip._lines or {}) do lines[#lines + 1] = line end
	return lines
end

-- Chat frames: AddMessage keeps the line, like print().
function Widget:AddMessage(text) W.output[#W.output + 1] = tostring(text) end

function CreateFrame(objectType, name, parent, template)
	if type(objectType) ~= "string" or not OBJECT_TYPES[objectType] then
		error("CreateFrame(): Unknown frame type '" .. tostring(objectType) .. "'", 2)
	end
	if name ~= nil and type(name) ~= "string" then
		error("CreateFrame(): bad argument #2 (string expected)", 2)
	end
	if name and rawget(_G, name) ~= nil and type(_G[name]) == "table" and getmetatable(_G[name]) == Widget then
		error('CreateFrame(): a frame named "' .. name .. '" already exists', 2)
	end
	local w = newWidget(objectType, name, parent or UIParent)
	w._template = template
	if objectType == "Button" or objectType == "CheckButton" then
		w._fontString = newWidget("FontString", nil, w)
	end
	if name then _G[name] = w end
	frames[#frames + 1] = w
	w._seq = #frames
	return w
end

UIParent = newWidget("Frame", "UIParent", nil)
UIParent._width, UIParent._height = 1920, 1080
frames[#frames + 1] = UIParent
UIParent._seq = #frames
Minimap = CreateFrame("Minimap", "Minimap", UIParent)
Minimap:SetSize(140, 140)
GameTooltip = CreateFrame("GameTooltip", "GameTooltip", UIParent)
GameTooltip:Hide()
DEFAULT_CHAT_FRAME = CreateFrame("ScrollingMessageFrame", "ChatFrame1", UIParent)
ChatFrame1 = DEFAULT_CHAT_FRAME

-- Used by OnUpdate dispatch (30_timers.lua).
function Mock.RunOnUpdate(dt)
	for _, frame in ipairs({ unpack(updaters) }) do
		if (frame._scripts.OnUpdate or frame._hooks.OnUpdate) and frame:IsVisible() then
			runScript(frame, "OnUpdate", dt)
		end
	end
end

-- Slash commands: SlashCmdList and SLASH_<NAME><n> globals, as AceConsole registers them.
SlashCmdList = {}
hash_SlashCmdList = {}

-- Types a command in the chat box: Mock.Slash("/atw help"). Returns true when a handler ran.
function Mock.Slash(line)
	local command, rest = line:match("^(/%S+)%s*(.*)$")
	if not command then
		error("Mock.Slash: expected a line starting with '/', got " .. tostring(line), 2)
	end
	command = command:lower()
	for key, handler in pairs(SlashCmdList) do
		local i = 1
		while true do
			local alias = rawget(_G, "SLASH_" .. key .. i)
			if not alias then break end
			if alias:lower() == command then
				Mock.safecall(handler, rest, DEFAULT_CHAT_FRAME)
				return true
			end
			i = i + 1
		end
	end
	return false
end
