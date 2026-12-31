-- Diagnostics: the report behind `/atw debug` (SPEC-01 §9, ARC-13) and the ring of the addon's own Lua errors. Lua 5.1.
-- Adapted from Azeroth Accord (Core/Diagnostics.lua), same owner, GPL-3.0 (ADR 0012): CleanError, the error ring, the
-- handler wrapper, Format, the length cap and Show come from there; the sections are Threatwarden's (SPEC-01 §9) and
-- the name scrubbing is reduced to what this addon can know (the player's name, surname and realm, player GUIDs).
--
-- Pure data: Diagnostics.Report() builds the text and touches no frame; Diagnostics.Show() hands it to the copy box
-- (UI/DiagnosticsBox.lua) when there is one, else prints it. The report is English on purpose (it is pasted into bug
-- reports, ADR 0009 rule 5) and never holds a player, surname, guild or realm name, a player GUID or a folder of the
-- player's computer: every section is made of fixed words, ids, states and numbers, the free texts (error messages)
-- are cleaned (CleanError) and the whole report is scrubbed (Redact).
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Diag = {}
ns.Diagnostics, ns.modules.Diagnostics = Diag, Diag

local Compat = ns.Compat
local type, tostring, pcall, ipairs, pairs = type, tostring, pcall, ipairs, pairs
local concat = table.concat

Diag.MAX_ERRORS = 10        -- distinct errors kept (the oldest goes first)
Diag.MAX_LENGTH = 300       -- characters kept of one error
Diag.SHORT_LENGTH = 120     -- a text this short is never cut (Compat keeps as much of a detail)
Diag.MAX_COUNT = 9999
Diag.MAX_CHARS = 30000      -- the report is cut here (the first sections are the ones that matter)
Diag.MIN_NAME = 2           -- the shortest name the game gives a character, in bytes
Diag.TITLE = "Azeroth Threatwarden diagnostics"

local errors = {}           -- { { text, count, at }, ... } oldest first
local installed, inside = false, false
Diag.errors = errors

---------------------------------------------------------------------------------------------------------------------
-- The error ring
---------------------------------------------------------------------------------------------------------------------
-- What takes the player's folders and the name of the WoW account out of a text, in this order: a pattern, what it becomes.
-- The rule of the account is the one of Azeroth Prestige (Core/Diagnostics.lua), same owner, GPL-3.0 (ADR 0012); so is the
-- idea that a folder may hold spaces. The separators are "/" by now. No folder holds a ":", a double quote or a "|": a
-- path ends there, and before an apostrophe unless a letter or a digit follows it. "\1" stands for the start of a path
-- while its folders go, so what follows a path (the line number, the text) stays.
local FOLDERS = {
	"%f[%a]%a:/[^:\"|]-/AddOns/", "",             -- C:/Games/WoW/_forever_/Interface/AddOns/
	"/[Uu]sers/[^:\"|]-/AddOns/", "",             -- a home folder before Interface/AddOns/
	"/[Hh]ome/[^:\"|]-/AddOns/", "",
	"/[^%s:]-/Interface/AddOns/", "",             -- any other folder before it
	"Interface/AddOns/", "",
	"%f[%a]%a:/", "\1",                           -- any other drive or home path starts here
	"/[Uu]sers/", "\1",
	"/[Hh]ome/", "\1",
	"\1[^:\"'|]*/", "\1",                         -- its folders
	"\1[^:\"'|]*'%w[^:\"'|]*/", "\1",             -- one with an apostrophe in its name
	"\1[^:\"'|]-%.[ltx][uxom][atcl]%f[^%w]", "<path>",   -- up to a lua, txt, toc or xml file: the text after it stays
	"\1[^:\"'|]*", "<path>",                      -- no such file: up to the end of what may be a name
	"Account/[^/:\"|]+/", "Account/<account>/",   -- WTF/Account/<name>/SavedVariables/
	"Account/[^/:\"'|]+", "Account/<account>",
}

-- The error text without the player's folders: `Interface\AddOns\AzerothThreatwarden\Core\Compat.lua:12: boom`
-- becomes `AzerothThreatwarden/Core/Compat.lua:12: boom`; any other drive or home path becomes `<path>`, the account's
-- folder `Account/<account>`; one line, a length limit. A secret value is never turned into text.
function Diag.CleanError(message)
	if Compat and Compat.IsSecret(message) then return "<secret value>" end
	local text = message == nil and "" or tostring(message)
	text = text:gsub("\r", ""):gsub("\n", " | ")
	text = text:gsub("\\", "/")                                  -- one kind of separator from here on
	if text:find("/", 1, true) then
		for i = 1, #FOLDERS, 2 do text = text:gsub(FOLDERS[i], FOLDERS[i + 1]) end
	end
	-- A text that may be cut loses the names first, or half a name would stay. A short one is left to Report: this
	-- runs on ticks too (Compat's capability details), where looking the names up would make garbage.
	if #text > Diag.SHORT_LENGTH then text = Diag.Redact(text) end
	if #text > Diag.MAX_LENGTH then text = text:sub(1, Diag.MAX_LENGTH - 3) .. "..." end
	return text
end

-- Keeps one error. The same text as the latest one only raises its counter.
function Diag.Record(message)
	local text = Diag.CleanError(message)
	local now = Compat and Compat.Now() or 0
	local last = errors[#errors]
	if last and last.text == text then
		if last.count < Diag.MAX_COUNT then last.count = last.count + 1 end
		last.at = now
		return
	end
	errors[#errors + 1] = { text = text, count = 1, at = now }
	while #errors > Diag.MAX_ERRORS do table.remove(errors, 1) end
end

function Diag.Errors() return errors end
function Diag.ClearErrors() for i = #errors, 1, -1 do errors[i] = nil end end

-- Wraps the client's error handler once: an error whose text names this addon is kept, then goes on to the previous
-- handler unchanged. Errors of other addons are not recorded.
function Diag.Install()
	if installed or not Compat then return false end
	local previous = Compat.ErrorHandler()
	local ok = Compat.SetErrorHandler(function(message, ...)
		if not inside then
			inside = true
			pcall(function()
				if not Compat.IsSecret(message) and tostring(message):find(ADDON_NAME, 1, true) then
					Diag.Record(message)
				end
			end)
			inside = false
		end
		if previous then return previous(message, ...) end
		return message
	end)
	installed = ok
	return ok
end

---------------------------------------------------------------------------------------------------------------------
-- Names: scrubbed from the report, for the sake of its free texts (the error messages)
---------------------------------------------------------------------------------------------------------------------
-- On WoW Forever a character is Name-Surname-Realm. What the client answers for the player is not known (SPEC-09 Q111,
-- probe P9), so no shape is assumed: every answer of Compat.PlayerNames is cut into its parts, and each part, each
-- answer, the answer without its separators and every form of the realm is taken out. What is written next to them as a
-- name is written goes with them. The proposed answer of Q111 is applied here (identity and absorb) and nowhere else.
--
-- The edges of a name: the letters are spelled out because %w follows the C locale. A byte that is not ASCII is not
-- counted as part of a word: it may be a quote or a dash as well as a letter, and replacing too much is the safe side.
local WORD = "[A-Za-z0-9_]"
local RUN = "[A-Za-z0-9'\128-\255]+"          -- a part of a name: ASCII letters, digits, apostrophes, any other byte
local CAPITAL = "[A-Z\195-\197\208\209]"       -- how a surname begins: A-Z, an accented Latin or a Cyrillic letter
local PLAYER, REALM, OTHER = "\1", "\2", "\3"    -- stand for the placeholders while the text is worked on
local PLACEHOLDERS = { [PLAYER] = "<player>", [REALM] = "<realm>", [OTHER] = "<player>" }

-- The strings to take out, longest first, and whether the client named a surname.
local function identity()
	local terms, seen, parts, partCount = {}, {}, {}, 0
	local function add(text, marker)
		if #text >= Diag.MIN_NAME and not seen[text] then
			seen[text] = true
			terms[#terms + 1] = { text = text, marker = marker }
		end
	end
	if not Compat then return terms, false end
	pcall(function()
		for _, realm in ipairs(Compat.RealmNames()) do
			add(realm, REALM)
			add((realm:gsub("%s", "")), REALM)
			add((realm:gsub("[%s%-]", "")), REALM)                -- as in a link
			add((realm:gsub("%s+", "-")), REALM)
			local base = realm:match("^(.-)%s*%b()$")             -- without the tag in brackets
			if base and #base > Diag.MIN_NAME then
				add(base, REALM)
				add((base:gsub("[%s%-]", "")), REALM)
			end
		end
		local realms = #terms
		for _, value in ipairs(Compat.PlayerNames()) do
			value = value:gsub("\194\160", " ")                    -- a no-break space separates too
			if not seen[value] then                               -- not the realm itself
				for i = 1, realms do                              -- "Name-Surname-Realm": the name is before the realm
					local form = terms[i].text
					local head = value:sub(1, -#form - 1)
					if value:sub(-#form) == form and head:find("[%s%p]$") then value = head break end
				end
				local list = {}
				for part in value:gmatch(RUN) do
					if part:find("%D") then
						list[#list + 1] = part
						if not parts[part] then parts[part], partCount = true, partCount + 1 end
					end
				end
				for _, part in ipairs(list) do add(part, PLAYER) end
				if #list > 1 then
					add((value:gsub("[%s%p]+$", "")), PLAYER)
					add(concat(list), PLAYER)
				end
			end
		end
	end)
	table.sort(terms, function(a, b) return #a.text > #b.text end)
	return terms, partCount > 1
end

-- `text` with every `name` that neither continues a word nor goes on in one replaced by `marker`.
local function replaceWord(text, name, marker)
	local out, from, search = {}, 1, 1
	while true do
		local s, e = text:find(name, search, true)
		if not s then break end
		if not text:sub(s - 1, s - 1):find(WORD) and not text:sub(e + 1, e + 1):find(WORD) then
			out[#out + 1] = text:sub(from, s - 1) .. marker
			from, search = e + 1, e + 1
		else
			search = s + 1
		end
	end
	out[#out + 1] = text:sub(from)
	return concat(out)
end

-- What is written with a name the client gave, and is a name too: a surname it did not give, the realm after a name,
-- another character of the player's realm.
local function absorb(text, surnameKnown)
	if not surnameKnown then                                      -- "Name Surname"
		text = text:gsub(PLAYER .. " " .. CAPITAL .. "[A-Za-z0-9'\128-\255]*", PLAYER)
	end
	local n
	repeat text, n = text:gsub(PLAYER .. " " .. PLAYER, PLAYER) until n == 0
	text = text:gsub(RUN .. "%-" .. REALM, OTHER .. "-" .. REALM)   -- "Someone-Realm" of the player's realm
	repeat
		local joined, after, before
		text, joined = text:gsub("([" .. PLAYER .. OTHER .. "])%-[" .. PLAYER .. REALM .. OTHER .. "]", "%1")
		text, after = text:gsub("([" .. PLAYER .. OTHER .. "])%-" .. RUN, "%1")
		text, before = text:gsub(RUN .. "%-" .. OTHER, OTHER)
	until joined + after + before == 0
	return text
end

-- `text` with the player's name, surname and realm, in any of their shapes, and anything shaped like a player GUID
-- replaced, whole words only.
function Diag.Redact(text)
	if type(text) ~= "string" or text == "" then return text end
	text = text:gsub("Player%-%d+%-%x+", "<guid>")
	-- another player as the recordings keep one (Session.SavedName, ADR 0042)
	text = text:gsub("[A-Za-z0-9'\128-\255%-]+%-Forever%f[^A-Za-z0-9_]", "<player>")
	local terms, surnameKnown = identity()
	for _, term in ipairs(terms) do text = replaceWord(text, term.text, term.marker) end
	if text:find("[" .. PLAYER .. REALM .. "]") then
		text = absorb(text, surnameKnown):gsub("[" .. PLAYER .. REALM .. OTHER .. "]", PLACEHOLDERS)
	end
	return text
end

---------------------------------------------------------------------------------------------------------------------
-- The sections (SPEC-01 §9)
---------------------------------------------------------------------------------------------------------------------
local function yesNo(v) return v and "yes" or "no" end

function Diag.HeaderLines()
	local version = Compat and Compat.AddonVersion()
	local dev = version == nil or version:find("@", 1, true) ~= nil
	return {
		Diag.TITLE,
		"addon: " .. (version and not dev and version or "development copy"),
		"development build: " .. yesNo(dev),
	}
end

function Diag.ClientLines()
	local info = Compat and Compat.BuildInfo() or {}
	local Locale = ns.Locale
	local setting = ns.Config and ns.Config.Get and ns.Config:Get("account.settings.language") or "auto"
	local missing = Locale and Locale.MissingKeys and #Locale.MissingKeys() or 0
	return {
		("client: %s (build %s, %s)"):format(tostring(info.version or "?"), tostring(info.build or "?"),
			tostring(info.date or "?")),
		"interface: " .. tostring(info.interface or "?"),
		("project id: %s, WoW Forever: %s"):format(tostring(info.projectID or "?"), yesNo(info.isForever)),
		"mode: " .. ((ns.addon and ns.addon.isForever == false) and "diagnostic (unsupported client)" or "normal"),
		"client language: " .. (Compat and Compat.ClientLocale() or "?"),
		("language: setting %s, active %s"):format(tostring(setting), Locale and Locale.Active() or "?"),
		"missing language keys: " .. missing,
		"instance: " .. tostring(Compat and Compat.InstanceType() or "?"),
	}
end

function Diag.FeatureLines()
	local Features = ns.Features
	if not Features then return { "not loaded" } end
	local on, off = {}, {}
	for name, value in pairs(Features) do
		if type(value) == "boolean" then
			if value then on[#on + 1] = name else off[#off + 1] = name end
		end
	end
	table.sort(on)
	table.sort(off)
	return { "on: " .. (#on > 0 and concat(on, ", ") or "none"), "off: " .. (#off > 0 and concat(off, ", ") or "none") }
end

-- The saved data (SPEC-01 §9): schema per variable, read-only, `corrupt`, problems corrected, size. Core/Config.lua
-- knows them; without it (a file failed to load) only whether the variables exist.
Diag.SAVED_VARIABLES = { "AzerothThreatwardenDB", "AzerothThreatwardenCharDB" }

function Diag.SavedLines()
	local Config = ns.Config
	if Config and Config.DebugLines then return Config:DebugLines() end
	local lines = { "Config not loaded" }
	for _, name in ipairs(Diag.SAVED_VARIABLES) do
		lines[#lines + 1] = name .. ": " .. (type(_G[name]) == "table" and "present" or "nothing saved")
	end
	return lines
end

function Diag.MemoryLines()
	local kb = Compat and Compat.AddonMemoryKB()
	local fps = Compat and Compat.Framerate()
	return {
		"addon memory: " .. (kb and ("%.1f KB"):format(kb) or "unknown"),
		"framerate: " .. (fps and ("%.0f fps"):format(fps) or "unknown"),
	}
end

function Diag.ErrorLines()
	if #errors == 0 then return { "no addon errors recorded this session" } end
	local lines = {}
	for i = #errors, 1, -1 do   -- latest first
		local e = errors[i]
		lines[#lines + 1] = Diag.Redact((e.count > 1 and ("x" .. e.count .. " ") or "") .. e.text)
	end
	return lines
end

---------------------------------------------------------------------------------------------------------------------
-- Blocked and forbidden actions (M8.3, SPEC-07 §3.5, SPEC-09 Q29)
---------------------------------------------------------------------------------------------------------------------
-- While the overlay on the game's raid frames is on (UI/RaidOverlay.lua) or the addon's nameplates are (UI/Plates.lua,
-- M14.4, SPEC-10 §12), each calls WatchActions(true, who), the client's ADDON_ACTION_BLOCKED and ADDON_ACTION_FORBIDDEN
-- (RestrictedActions in the dump: the addon's name and the function) are counted: all of them, and those that name this
-- addon. The function is kept as a fixed word of the client (a secret or anything that is not a short plain name is
-- "?"). Nothing is registered while no part watches; the counts last for the session, from the first time one did.
-- Diag.OnAction(fn) calls fn(kind, ours, name) for each one counted (the plates' fallback of SPEC-10 §5.3), but for the
-- ones that Diag.ClaimActions' function says are its own (the chat message of Data/ControlNotice.lua, M24.3: the game
-- blocking it says nothing about the plates). The game's taint log stays the owner's check (Q29).
Diag.actions = { watching = false, since = nil, blocked = 0, forbidden = 0, blockedOurs = 0, forbiddenOurs = 0,
	last = nil, by = {} }
local actionListeners = {}
local claim = nil

local function plainWord(v)
	if Compat and Compat.IsSecret(v) then return nil end
	if type(v) ~= "string" or #v > 64 or v:find("[^%w_%.:%-]") then return nil end
	return v
end

-- One ADDON_ACTION_BLOCKED (kind "blocked") or ADDON_ACTION_FORBIDDEN ("forbidden"): (addon name, function).
function Diag.ActionSeen(kind, addonName, fn)
	local a = Diag.actions
	if kind ~= "blocked" and kind ~= "forbidden" then return false end
	a[kind] = a[kind] + 1
	local ours = plainWord(addonName) == ADDON_NAME
	if ours then a[kind .. "Ours"] = a[kind .. "Ours"] + 1 end
	a.last = ("%s %s%s"):format(kind, plainWord(fn) or "?", ours and " (this addon)" or "")
	if (Compat and Compat.IsSecret(fn)) or type(fn) ~= "string" then fn = nil end   -- the name as the game wrote it
	if claim then
		local whose = ours
		if Compat.IsSecret(addonName) then whose = nil end
		local ok, its = pcall(claim, whose, fn)
		if ok and its == true then return ours end
	end
	for i = 1, #actionListeners do pcall(actionListeners[i], kind, ours, fn) end
	return ours
end

-- fn(ours, name) is asked about each action counted, before the listeners: true when the action is its own, and then no
-- listener hears of it. ours: true, false, or nil when the client hides the addon's name; name: the function as the game
-- wrote it, nil when it hides it. One at a time; nil removes it.
function Diag.ClaimActions(fn)
	claim = type(fn) == "function" and fn or nil
end

-- fn(kind, ours, name) after each action counted; name as for Diag.ClaimActions.
function Diag.OnAction(fn)
	if type(fn) == "function" then actionListeners[#actionListeners + 1] = fn end
end

local actionEvents = { ADDON_ACTION_BLOCKED = "blocked", ADDON_ACTION_FORBIDDEN = "forbidden" }
local watcher

-- `who` ("overlay" by default, "plates") starts (true) or stops (false) watching; the events are registered while one
-- part watches. Returns true when they are registered now.
function Diag.WatchActions(on, who)
	local a = Diag.actions
	a.by[type(who) == "string" and who or "overlay"] = on == true or nil
	local want = next(a.by) ~= nil
	if want == a.watching then return a.watching end
	if not watcher then
		local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
		if not AceEvent then return false end
		watcher = {}
		AceEvent:Embed(watcher)
	end
	for event, kind in pairs(actionEvents) do
		if want then
			watcher:RegisterEvent(event, function(_, addonName, fn) Diag.ActionSeen(kind, addonName, fn) end)
		else
			watcher:UnregisterEvent(event)
		end
	end
	a.watching = want
	if want and not a.since then a.since = Compat and Compat.Now() or 0 end
	return want
end

-- The lines of the *Heatmap* and *Nameplates* sections of /atw debug about them (English, numbers and fixed words).
function Diag.ActionLines()
	local a = Diag.actions
	if not a.since then
		return { "blocked and forbidden actions: not counted (neither the raid frame overlay nor the nameplates were on)" }
	end
	return {
		("blocked and forbidden actions since first counted (%s now): blocked %d (this addon %d), forbidden %d (this addon %d)")
			:format(a.watching and "counting" or "not counting", a.blocked, a.blockedOurs, a.forbidden, a.forbiddenOurs),
		"last: " .. (a.last or "none"),
	}
end

local function call(fn)
	if type(fn) ~= "function" then return { "not loaded" } end
	return fn()
end

-- The sections in the order of SPEC-01 §9; the ones modules add with AddDebugSection come before the last errors.
function Diag.Collect()
	local sections = {
		{ title = "Client", fn = Diag.ClientLines },
		{ title = "Features", fn = Diag.FeatureLines },
		{ title = "APIs", fn = function() return call(Compat and Compat.ApiLines) end },
		{ title = "Capabilities", fn = function() return call(Compat and Compat.CapabilityLines) end },
		{ title = "Restrictions", fn = function() return call(Compat and Compat.RestrictionLines) end },
		{ title = "Saved data", fn = Diag.SavedLines },
		{ title = "Memory", fn = Diag.MemoryLines },
		{ title = "Bus", fn = function() return call(ns.Bus and ns.Bus.DebugLines) end },
		{ title = "Scheduler", fn = function() return call(ns.Scheduler and ns.Scheduler.DebugLines) end },
	}
	for _, section in ipairs(ns.addon and ns.addon.debugSections or {}) do
		sections[#sections + 1] = { title = section.title, fn = section.linesFn }
	end
	sections[#sections + 1] = { title = "Last errors", fn = Diag.ErrorLines }
	local out = {}
	for _, section in ipairs(sections) do
		local ok, lines = pcall(section.fn)
		if not ok then
			lines = { "error: " .. Diag.Redact(Diag.CleanError(lines)) }
		elseif type(lines) ~= "table" then
			lines = {}
		end
		out[#out + 1] = { title = section.title, lines = lines }
	end
	local okHeader, header = pcall(Diag.HeaderLines)
	return { header = okHeader and header or { Diag.TITLE }, sections = out }
end

-- data = { header = { "line", ... }, sections = { { title, lines }, ... } } -> the report text.
function Diag.Format(data)
	local out = {}
	for _, line in ipairs(data.header or {}) do out[#out + 1] = line end
	for _, section in ipairs(data.sections or {}) do
		out[#out + 1] = ""
		out[#out + 1] = "== " .. tostring(section.title) .. " =="
		for _, line in ipairs(section.lines or {}) do
			out[#out + 1] = (Compat and Compat.IsSecret(line)) and "<secret value>" or tostring(line)
		end
	end
	return concat(out, "\n")
end

local NL = "\n"
function Diag.Report()
	local text = Diag.Redact(Diag.Format(Diag.Collect()))   -- the whole text: a module's last error may name someone
	if #text > Diag.MAX_CHARS then
		local cut = text:sub(1, Diag.MAX_CHARS):gsub("[^" .. NL .. "]*$", "")
		text = cut .. (NL .. "... report cut at %d characters"):format(Diag.MAX_CHARS)
	end
	return text
end

-- /atw debug: the copy box when the interface has one, else the report line by line in the chat. Returns the text.
function Diag.Show()
	local text = Diag.Report()
	local box = ns.DiagnosticsBox
	if box and box.Open then
		local ok = pcall(box.Open, box, text)
		if ok then return text end
	end
	local addon = ns.addon
	for line in (text .. NL):gmatch("(.-)\n") do
		if addon and addon.Print then addon:Print(line) end
	end
	return text
end

Diag.Install()
if ns.addon then ns.addon.Diagnostics = Diag end
