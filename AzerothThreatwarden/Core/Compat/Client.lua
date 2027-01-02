-- Compat, the client: build, language, AddOns list, time and timers, screen, windows, colours, fonts, sounds
-- (SPEC-01 §8.2). A part of Core/Compat.lua (ADR 0045).
local ADDON_NAME, ns = ...
local Compat, P = ns.Compat, ns.CompatParts

local _G, type, pcall, ipairs = _G, type, pcall, ipairs
local AVAILABLE, Resolve, IsSecret, cleanText, Call, first, plainString, plainNumber, showable =
	P.AVAILABLE, P.Resolve, P.IsSecret, P.cleanText, P.Call, P.first, P.plainString, P.plainNumber, P.showable

---------------------------------------------------------------------------------------------------------------------
-- Client, addon, time
---------------------------------------------------------------------------------------------------------------------
local FOREVER_MIN_INTERFACE, FOREVER_MAX_INTERFACE = 16001, 19999

-- { version, build, date, interface, projectID, isForever } (nil fields when the client does not say).
function Compat.BuildInfo()
	local state, version, build, date, interface = Call("GetBuildInfo")
	local info = {}
	if state == AVAILABLE then
		info.version, info.build, info.date = plainString(version), plainString(build), plainString(date)
		info.interface = plainNumber(interface)
	end
	info.projectID = plainNumber(Compat.Readable(Resolve("WOW_PROJECT_ID")))
	info.isForever = Compat.IsForever()
	return info
end

-- true on WoW Forever (ARC-01): the project constants when the client has both (their value is P1), else the
-- Interface number of GetBuildInfo between 16001 and 19999.
function Compat.IsForever()
	local id, camelot = Compat.Readable(Resolve("WOW_PROJECT_ID")), Compat.Readable(Resolve("WOW_PROJECT_CAMELOT"))
	if id ~= nil and camelot ~= nil then return id == camelot end
	local state, _, _, _, interface = Call("GetBuildInfo")
	interface = state == AVAILABLE and plainNumber(interface)
	return interface and interface >= FOREVER_MIN_INTERFACE and interface <= FOREVER_MAX_INTERFACE or false
end

-- The client's language code ("enUS" when it cannot say).
function Compat.ClientLocale()
	return plainString((first("GetLocale"))) or "enUS"
end

-- Seconds since the epoch of the realm clock (GetServerTime), nil when unknown: the date of a `corrupt` entry of
-- Core/Config.lua (SPEC-02 §3.4) and, from M4, of the recorded sessions.
function Compat.ServerTime()
	return plainNumber((first("GetServerTime")))
end

-- `epoch` written with the strftime pattern `format` in the PC's own time zone (`date`), nil for an unknown time
-- (0 or no number) or a client that cannot say: the date of a recording in the Reports window.
function Compat.DateText(format, epoch)
	if type(format) ~= "string" or not plainNumber(epoch) or epoch <= 0 then return nil end
	return plainString((first("date", format, epoch)))
end

-- A field of the TOC of an addon folder, also one that is not loaded [to be tried in game]: a text, nil when the folder or
-- the field is not there or the client cannot say.
function Compat.AddonField(folder, field)
	return plainString((first("C_AddOns.GetAddOnMetadata", folder, field)))
end

-- The Version field of the TOC ("@project-version@" in a development copy), nil when unknown.
function Compat.AddonVersion() return Compat.AddonField(ADDON_NAME, "Version") end

-- Loads an addon folder with LoadOnDemand (LoadAddOn, M25.3: Data/WhatsNew.lua asks for the news folder, UI/LegendPage.lua for
-- the legend's, M18.15): true,
-- false and the client's word ("DISABLED", "MISSING"...) or "error", "missing function", or nil when the client says neither
-- yes nor why not (the dump lets both answers be absent). An error is kept for /atw debug. Never raises.
function Compat.LoadAddon(folder)
	local load = Resolve("C_AddOns.LoadAddOn")
	if type(load) ~= "function" then return false, "missing function" end
	local ok, loaded, why = pcall(load, folder)
	if not ok then
		if ns.Diagnostics then ns.Diagnostics.Record("LoadAddOn: " .. cleanText(loaded)) end
		return false, "error"
	end
	if IsSecret(loaded) then loaded = nil end
	if loaded == true then return true end
	if IsSecret(why) then why = nil end
	why = showable(why)
	if why or loaded == false then return false, why end
	return nil
end

-- The memory the client attributes to the addon, in KB, nil when unknown.
function Compat.AddonMemoryKB()
	first("UpdateAddOnMemoryUsage")
	return plainNumber((first("GetAddOnMemoryUsage", ADDON_NAME)))
end

function Compat.Framerate()
	return plainNumber((first("GetFramerate")))
end

-- Seconds of the client clock (GetTime), 0 when unknown. Allocation-free.
function Compat.Now()
	local fn = Resolve("GetTime")
	if type(fn) ~= "function" then return 0 end
	local ok, now = pcall(fn)
	if ok and not IsSecret(now) and plainNumber(now) then return now end
	return 0
end

-- Milliseconds of the profiling clock (debugprofilestop), nil when unknown. Allocation-free (Scheduler, ARC-09).
function Compat.ProfileMs()
	local fn = Resolve("debugprofilestop")
	if type(fn) ~= "function" then return nil end
	local ok, ms = pcall(fn)
	if ok and not IsSecret(ms) and plainNumber(ms) then return ms end
	return nil
end

-- A repeating client timer calling fn every `seconds`: the ticker, or nil when the client has no timers.
-- The handle is the addon's own table, never the client's: on WoW Forever the client's is NOT a Lua table (the dump calls
-- it `cbObject`; seen in the game by Azeroth Accord, its Core/Compat.lua, fix of 2026-12-05). Until 2026-12-20 this
-- function asked for a table and answered nil for a ticker that was running, so no tick of Core/Scheduler.lua ever worked.
-- A cancelled handle does nothing any more, also when the client's object cannot be cancelled.
local function cancelNative(native) native:Cancel() end

function Compat.NewTicker(seconds, fn)
	local new = Resolve("C_Timer.NewTicker")
	if type(new) ~= "function" or type(fn) ~= "function" then return nil end
	local handle = { cancelled = false, native = nil }
	local ok, native = pcall(new, seconds, function()
		if not handle.cancelled then fn() end
	end)
	if not ok then return nil end
	handle.native = native
	return handle
end

-- fn once after `seconds`; false when the client has no timers.
function Compat.After(seconds, fn)
	local after = Resolve("C_Timer.After")
	if type(after) ~= "function" or type(fn) ~= "function" then return false end
	return (pcall(after, seconds, fn))
end

function Compat.CancelTicker(ticker)
	if type(ticker) ~= "table" or ticker.cancelled ~= false then return end
	local native = ticker.native
	ticker.cancelled, ticker.native = true, nil
	if native ~= nil then pcall(cancelNative, native) end
end

-- Whether the client is in combat lockdown, false also when it cannot say; the second value is whether it could.
-- Allocation-free (the tick of Data/WhatsNew.lua).
local LOCKDOWN = { "C_RestrictedActions.InCombatLockdown", "InCombatLockdown" }
function Compat.InCombatLockdown()
	for i = 1, #LOCKDOWN do
		local fn = Resolve(LOCKDOWN[i])
		if type(fn) == "function" then
			local ok, v = pcall(fn)
			if ok and not IsSecret(v) and v ~= nil then return v == true, true end
		end
	end
	return false, false
end

-- "none", "party", "raid"... (a fixed word of the client, never the name of the instance), nil when unknown: no function,
-- an error, or either answer hidden. Allocation-free.
function Compat.InstanceType()
	local fn = Resolve("IsInInstance")
	if type(fn) ~= "function" then return nil end
	local ok, inside, kind = pcall(fn)
	if not ok or IsSecret(kind) or IsSecret(inside) then return nil end
	return showable(kind)
end

-- The type and the difficulty of the current instance (GetInstanceInfo, M4: the header of a recorded session, SPEC-02
-- §4.1): instanceType ("none", "party", "raid"... a fixed word of the client, never the instance's name, which is not
-- read) and difficultyID; each nil when the client cannot say or hides it.
function Compat.InstanceInfo()
	local fn = Resolve("GetInstanceInfo")
	if type(fn) ~= "function" then return nil, nil end
	local ok, _, kind, difficulty = pcall(fn)
	if not ok then return nil, nil end
	if IsSecret(kind) then kind = nil end
	if IsSecret(difficulty) then difficulty = nil end
	return showable(kind), plainNumber(difficulty)
end

-- The name of the zone the player is in (GetRealZoneText, M4): kept only in a recorded session (SPEC-02 §4.1), never in
-- the report of /atw debug. nil when absent, empty or secret.
function Compat.ZoneText()
	local fn = Resolve("GetRealZoneText")
	if type(fn) ~= "function" then return nil end
	local ok, zone = pcall(fn)
	if not ok or IsSecret(zone) then return nil end
	return plainString(zone)
end

-- Everything the client calls the player and the player's realm, only to take them out of the report
-- (Core/Diagnostics.lua); never stored. On WoW Forever a character is Name-Surname-Realm, and what each call answers for
-- it is not known (SPEC-09 Q111, probe P9): every call is asked, and every readable answer of both its returns counts.
local NAME_CALLS = { "UnitName", "UnitNameUnmodified", "UnitFullName" }

local function addName(list, value)
	if not IsSecret(value) and plainString(value) then list[#list + 1] = value end
end

-- The two returns of path(a), nothing when it is missing or fails. Straight under pcall, not Call: Call cleans the text
-- of an error, which asks for these names again, once per call that fails.
local function nameCall(path, a)
	local fn = Resolve(path)
	if type(fn) ~= "function" then return nil end
	local ok, one, two = pcall(fn, a)
	if ok then return one, two end
	return nil
end

function Compat.PlayerNames()
	local out = {}
	for _, path in ipairs(NAME_CALLS) do
		local name, second = nameCall(path, "player")
		addName(out, name)
		addName(out, second)
	end
	-- the same answers with the surname's separator, whatever it is, written as the one of the links
	for i = 1, #out do addName(out, (nameCall("C_NameUtil.ReplaceSurnameSeparatorWithLinkSeparator", out[i]))) end
	return out
end

function Compat.RealmNames()
	local out = {}
	addName(out, (nameCall("GetRealmName")))
	addName(out, (nameCall("GetNormalizedRealmName")))
	return out
end

-- The client's error handler, and a way to wrap it (Core/Diagnostics.lua).
function Compat.ErrorHandler()
	local get = Resolve("geterrorhandler")
	if type(get) ~= "function" then return nil end
	local ok, handler = pcall(get)
	if ok and type(handler) == "function" then return handler end
	return nil
end

function Compat.SetErrorHandler(fn)
	local set = Resolve("seterrorhandler")
	if type(set) ~= "function" or type(fn) ~= "function" then return false end
	return (pcall(set, fn))
end

-- Hands an error to the client's handler (shown in the error frame, kept by Diagnostics) without raising.
function Compat.ReportError(message)
	local handler = Compat.ErrorHandler()
	if handler then pcall(handler, message) end
end

-- The interface frames the dump does not list (FrameXML), looked up when used: nil when the client has none.
function Compat.UIParent()
	local parent = Resolve("UIParent")
	return type(parent) == "table" and parent or nil
end

-- What is on the player's screen (M25.3, SPEC-13 §3.2), for the quiet moment of the What's new popup. Allocation-free, and cheap:
-- the names are plain globals, looked up without Resolve, and an answer that is not there is not asked about its secrecy.
local Screen = {}
Compat.Screen = Screen
local CINEMATICS = { "InCinematic", "IsInCinematicScene" }
local PANELS = { "left", "center", "right", "doublewide", "fullscreen" }           -- the places of the game's windows
local WINDOWS = { "WorldMapFrame", "GameMenuFrame", "SettingsPanel" }   -- interface code, not in the dump: absent is an answer

-- Whether a frame of the game is shown: true, false, or nil when it is no frame or cannot say. Nothing but the call under
-- pcall touches the frame, so one that were hidden would only fail it.
local function isShown(frame) return frame:IsShown() end
local function frameShown(frame)
	if type(frame) ~= "table" then return nil end
	local ok, shown = pcall(isShown, frame)
	if not ok or type(shown) ~= "boolean" or IsSecret(shown) then return nil end
	return shown
end

-- Whether a film is running: only a readable yes counts [to be tried in game].
function Screen.Cinematic()
	for i = 1, #CINEMATICS do
		local fn = _G[CINEMATICS[i]]
		if type(fn) == "function" then
			local ok, yes = pcall(fn)
			if ok and type(yes) == "boolean" and not IsSecret(yes) and yes then return true end
		end
	end
	return false
end

-- Whether the player hid the interface (Alt-Z): true, false, or nil when the client cannot say.
function Screen.Hidden()
	local shown = frameShown(_G.UIParent)
	if shown == nil then return nil end
	return not shown
end

-- The game's window that is open, as a fixed word (its place, or the frame's name), nil without one; the second value is
-- false when GetUIPanel is missing, failed or hid its answer: then only the three frames were looked at.
function Screen.Window()
	local get, sure = _G.GetUIPanel, true
	if type(get) == "function" then
		for i = 1, #PANELS do
			local ok, panel = pcall(get, PANELS[i])
			if not ok then
				sure = false
			elseif type(panel) ~= "nil" then
				if IsSecret(panel) then
					sure = false
				elseif panel and frameShown(panel) ~= false then
					return PANELS[i], sure
				end
			end
		end
	else
		sure = false
	end
	for i = 1, #WINDOWS do
		if frameShown(_G[WINDOWS[i]]) == true then return WINDOWS[i], sure end
	end
	return nil, sure
end

-- The height of the physical screen in pixels (UI/Theme.lua, one physical pixel), nil when the client cannot say.
function Compat.PhysicalScreenHeight()
	local fn = Resolve("GetPhysicalScreenSize")
	if type(fn) ~= "function" then return nil end
	local ok, _, height = pcall(fn)
	if ok and not Compat.IsSecret(height) and type(height) == "number" and height > 0 then return height end
	return nil
end

-- Where the pointer is, in the pixels of the screen (GetCursorPosition): x, y, or nil when the client cannot say or
-- hides it. A frame's own coordinates are these divided by its effective scale. Allocation-free: it runs while the pointer
-- is over the timeline (SPEC-05 §4.8). How it follows the UI and window scale is [to be tried in game].
function Compat.CursorPosition()
	local fn = Resolve("GetCursorPosition")
	if type(fn) ~= "function" then return nil end
	local ok, x, y = pcall(fn)
	if not ok or IsSecret(x) or IsSecret(y) or not plainNumber(x) or not plainNumber(y) then return nil end
	return x, y
end

-- Flashes the game's icon in the taskbar (FlashClientIcon, SPEC-11 §5): true when the client took the call, else false
-- and why ("missing" or "error"). `briefly` defaults to false; that the game then flashes until the player comes back to
-- it, and does nothing while its window is in front, is [to be tried in game]. Never raises and allocates nothing.
function Compat.FlashClient(briefly)
	local fn = Resolve("FlashClientIcon")
	if type(fn) ~= "function" then return false, "missing" end
	if not pcall(fn, briefly == true) then return false, "error" end
	return true, nil
end

-- Whether a modifier key is held: name "shift", "ctrl" or "alt" (the keys of the replay window, SPEC-05 §5.5): true or
-- false, nil when the client cannot say or hides it.
local MODIFIERS = { shift = "IsShiftKeyDown", ctrl = "IsControlKeyDown", alt = "IsAltKeyDown" }
function Compat.ModifierDown(name)
	local fn = MODIFIERS[name] and Resolve(MODIFIERS[name])
	if type(fn) ~= "function" then return nil end
	local ok, down = pcall(fn)
	if not ok or IsSecret(down) or type(down) ~= "boolean" then return nil end
	return down
end

-- A colour object for the widget methods that want one (SetGradient); a plain table when the client has no CreateColor.
function Compat.CreateColor(r, g, b, a)
	local fn = Resolve("CreateColor")
	if type(fn) == "function" then
		local ok, colour = pcall(fn, r, g, b, a)
		if ok and colour then return colour end
	end
	return { r = r, g = g, b = b, a = a }
end

-- The game's font files of the alphabets other than the client's own (M19.2, SPEC-08 §11.2, ADR 0029 point 2): the
-- files the game's Fonts.xml gives to the members of its font families on the live clients, one for text and one for
-- the display face. Whether a client of another language has them is [probe P18] (a hypothesis until then); a file
-- that is not there makes SetFont answer false, and UI/Theme.lua tries the next candidate.
Compat.GAME_FONT_FILES = {
	russian = { STANDARD = "Fonts\\FRIZQT___CYR.TTF", FRIZQT = "Fonts\\FRIZQT___CYR.TTF" },
	korean = { STANDARD = "Fonts\\2002.TTF", FRIZQT = "Fonts\\2002B.TTF" },
	simplifiedchinese = { STANDARD = "Fonts\\ARKai_T.ttf", FRIZQT = "Fonts\\ARKai_C.ttf" },
	traditionalchinese = { STANDARD = "Fonts\\blei00d.TTF", FRIZQT = "Fonts\\bHEI01B.TTF" },
}
-- The alphabet of the client's own fonts: what its STANDARD_TEXT_FONT draws.
local CLIENT_ALPHABET = { ruRU = "russian", koKR = "korean", zhCN = "simplifiedchinese", zhTW = "traditionalchinese" }
function Compat.ClientAlphabet()
	return CLIENT_ALPHABET[Compat.ClientLocale()] or "roman"
end

-- The path of a font of the game, the fallback of an addon font: "FRIZQT" for the display face, anything else for text.
-- `alphabet` (M19.2): "roman" (or nil), "russian", "korean", "simplifiedchinese" or "traditionalchinese"; the client's
-- own alphabet is its STANDARD_TEXT_FONT / UNIT_NAME_FONT (interface globals the dump does not list, row ui.GameFonts),
-- another one the file of GAME_FONT_FILES.
function Compat.GameFontPath(key, alphabet)
	if alphabet and alphabet ~= "roman" and alphabet ~= Compat.ClientAlphabet() then
		local files = Compat.GAME_FONT_FILES[alphabet]
		if files then return files[key == "FRIZQT" and "FRIZQT" or "STANDARD"] end
	end
	local path = Resolve(key == "FRIZQT" and "UNIT_NAME_FONT" or "STANDARD_TEXT_FONT")
	return type(path) == "string" and path or "Fonts\\FRIZQT__.TTF"
end

-- The 9-slice mode of a texture (Enum.UITextureSliceMode.Stretched), 0 when the client does not name it.
function Compat.SliceModeStretched()
	local mode = Resolve("Enum.UITextureSliceMode.Stretched")
	return type(mode) == "number" and mode or 0
end

-- Plays the sound kit `kit` of the game (the sound of an alert, Data/Alerts.lua, SPEC-04 §1.4): true when the client
-- took the call, else false and why ("no-kit", "missing", "error", or "refused" when the client answers that it did not
-- play it). Both paths of the dump take the kit first; every other argument keeps its default. Never raises and
-- allocates nothing. Whether the kit exists and is heard on Forever is [to be tried in game].
function Compat.PlaySound(kit)
	if IsSecret(kit) or plainNumber(kit) == nil then return false, "no-kit" end
	local fn = Resolve("PlaySound")
	if type(fn) ~= "function" then fn = Resolve("C_Sound.PlaySound") end
	if type(fn) ~= "function" then return false, "missing" end
	local ok, played = pcall(fn, kit)
	if not ok then return false, "error" end
	if not IsSecret(played) and played == false then return false, "refused" end
	return true, nil
end

-- Whether the game's own threat warning is on (ALR-03, the note of the *Alerts* card): true or false, nil when the
-- client does not say (no function, an error, a secret or another type). What it shows on Forever is [to be tried in
-- game].
function Compat.ThreatWarningEnabled()
	local value = first("IsThreatWarningEnabled")
	if type(value) == "boolean" then return value end
	return nil
end

-- Whether the game shows the enemy nameplates (the note of the *Plateswarden* card): true or false, or nil and why
-- ("missing", "error", "secret", "nil"). The name of the setting is not in the dump [probe P13]. Read only.
function Compat.EnemyPlatesShown()
	local fn = Resolve("GetCVarBool")
	if type(fn) ~= "function" then return nil, "missing" end
	local ok, value = pcall(fn, "nameplateShowEnemies")
	if not ok then return nil, "error" end
	if Compat.IsSecret(value) then return nil, "secret" end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value
end

-- Reloads the interface (the *Reload now* button of Settings): true when the client took the call. A click is the
-- hardware event the client may ask for.
function Compat.Reload()
	local fn = Resolve("C_UI.Reload")
	if type(fn) ~= "function" then fn = Resolve("ReloadUI") end
	if type(fn) ~= "function" then return false end
	return (pcall(fn))
end

-- The game's own Settings window (interface code the dump does not list [to be tried in game]): true when a panel can
-- be registered in it.
function Compat.HasSettingsPanel()
	return type(Resolve("Settings.RegisterCanvasLayoutCategory")) == "function"
		and type(Resolve("Settings.RegisterAddOnCategory")) == "function"
end

-- Adds `frame` to Options > AddOns under `name`. Returns the category, or nil and "unavailable" or "failed". Never
-- raises.
function Compat.RegisterSettingsPanel(frame, name)
	if not Compat.HasSettingsPanel() then return nil, "unavailable" end
	local ok, category = pcall(function()
		local made = Resolve("Settings.RegisterCanvasLayoutCategory")(frame, name)
		Resolve("Settings.RegisterAddOnCategory")(made)
		return made
	end)
	if ok and category then return category end
	if not ok and ns.Diagnostics then ns.Diagnostics.Record(category) end
	return nil, "failed"
end

-- Esc closes the named frame (UISpecialFrames). False when the client has no such list.
function Compat.CloseOnEscape(frameName)
	local list = Resolve("UISpecialFrames")
	if type(list) ~= "table" or type(frameName) ~= "string" then return false end
	for i = 1, #list do
		if list[i] == frameName then return true end
	end
	list[#list + 1] = frameName
	return true
end
