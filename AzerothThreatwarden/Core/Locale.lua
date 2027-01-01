-- Locale: the addon's own language tables (SPEC-01 §10, ADR 0009 and its update). Lua 5.1.
-- Every file of Locales/ registers its table whatever the client's language; ns.L answers in the active language with
-- English as the fallback. AceLocale is not used: its choice of language is global for every Ace addon.
-- Until ADDON_LOADED the active language is the client's; at ADDON_LOADED Core/Init.lua calls Locale.Apply with
-- `account.settings.language` of Core/Config.lua (SPEC-09 Q5: `auto` follows GetLocale(), `enUS` and `itIT` force it),
-- so a change made in Settings takes effect after /reload.
-- M19.2 (SPEC-08 §11, ADR 0029): the aliases of SPEC-09 Q115, the review mark of each file (`LANGUAGE_REVIEW`: "source",
-- "machine" or "reviewed", LOC-08) and the question UI/Theme.lua answers, whether a language has a font that loads on
-- this client (Locale.SetUsable): a language that has none is listed but cannot be chosen, and `auto` falls back to
-- English on such a client (Q117). `auto` follows GetLocale() only, never the system's language (Q120), and picks a
-- machine translation too (Q113).
-- Memory (SPEC-08 LOC-11, SPEC-09 Q124, the owner 2026-12-09): a file registers its four marks (HEADER, what the Language
-- card reads) and a function that builds the rest. Only English and the active language are built, at ADDON_LOADED;
-- every other builder is dropped, so the garbage collector frees it with its strings, and the addon weighs the same
-- however many languages ship. Another language is shown after a /reload, which the Language card says and offers. A
-- file may still register a plain table (a translator's partial file): it is kept as it is.
-- The texts only the reports say are in their folder (M27.4, ADR 0043): its Locales/ call Locale.Add when it is loaded, and
-- the strings of a language that is built join its table, so `L` answers with them like any other.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Locale = { BASE = "enUS" }
ns.Locale, ns.modules.Locale = Locale, Locale

local tables = {}          -- [code] = { KEY = "text" }
local missing = {}         -- keys with no English string, [key] = true (for /atw debug)
local active = {}          -- the table of the active language
local activeCode = Locale.BASE
local builders = {}        -- [code] = function returning the strings of a language not built yet
local whole = {}           -- [code] = true for a language that is built (not only its marks)
local applied = false      -- Locale.Apply has run: a file registered later (a test reloading it) is built at once

-- What every language keeps, built or not: the marks the Language card reads (Locale.Name, Locale.Text, Locale.Review).
Locale.HEADER = { "LANGUAGE_NAME", "LANGUAGE_NAME_EN", "LANGUAGE_REVIEW", "LANGUAGE_MACHINE_NOTE" }

-- Builds a registered language: its marks and the rest in one table. Returns that table.
local function build(code)
	local make = builders[code]
	whole[code] = true
	if make then
		builders[code] = nil
		local strings = make()
		for key, text in pairs(tables[code]) do
			if strings[key] == nil then strings[key] = text end
		end
		tables[code] = strings
	end
	return tables[code]
end

-- Client languages that share the table of another (SPEC-09 Q115): one neutral Spanish file, one Brazilian Portuguese.
local ALIASES = { enGB = "enUS", esMX = "esES", ptPT = "ptBR" }
Locale.ALIASES = ALIASES

-- The values of LANGUAGE_REVIEW (SPEC-08 LOC-08): English is the source, an AI's file is "machine" until a native
-- speaker reviews it in a pull request.
Locale.REVIEWS = { source = true, machine = true, reviewed = true }

-- usable(code) -> ok, reason: set by UI/Theme.lua (the fonts of the language's script); nil: every language is usable.
local usable

local L = setmetatable({}, {
	__index = function(_, key)
		local text = active[key]
		if text == nil then text = tables[Locale.BASE] and build(Locale.BASE)[key] end
		if text == nil then
			missing[key] = true
			return key       -- visible on screen, so it gets noticed
		end
		return text
	end,
})
ns.L = L

-- The client's language code, "enUS" when the client cannot say.
-- Core/Compat.lua loads before this file, because the language is asked while the files of Locales/ load.
local function clientLocale()
	local code = ns.Compat and ns.Compat.ClientLocale()
	return type(code) == "string" and code or Locale.BASE
end

-- Whether a registered language can be drawn on this client: ok, and the reason when not (a locale key). English always.
function Locale.Usable(code)
	if code == Locale.BASE or not usable then return true end
	local ok, why = usable(code)
	return ok and true or false, why
end

-- UI/Theme.lua tells which languages have a font that loads (fn(code) -> ok, reasonKey); nil forgets it.
function Locale.SetUsable(fn)
	usable = fn
end

-- The language a setting stands for: "auto" (or nil) follows the client, a language without a file or without a font
-- that loads falls back to English. Changes nothing (Settings asks it whether a /reload would change the language).
function Locale.Resolve(setting)
	local code = setting
	if code == nil or code == "auto" then code = clientLocale() end
	code = ALIASES[code] or code
	if not tables[code] or not Locale.Usable(code) then code = Locale.BASE end
	return code
end

-- Picks the active language of `setting` (see Locale.Resolve). Returns the code applied.
function Locale.Apply(setting)
	local code = Locale.Resolve(setting)
	if tables[Locale.BASE] then build(Locale.BASE) end
	activeCode, active = code, tables[code] and build(code) or {}
	applied = true
	return code
end

-- Drops the builders of the languages not on screen (Core/Init.lua, after Apply): they are never built, and the garbage
-- collector frees their functions and strings. Returns how many were dropped.
function Locale.Release()
	local count = 0
	for code, strings in pairs(tables) do
		if code ~= Locale.BASE and code ~= activeCode then
			-- the client's language, built while the files loaded, shrinks back to its marks when another was chosen
			local marks = {}
			for _, key in ipairs(Locale.HEADER) do marks[key] = rawget(strings, key) end
			tables[code], builders[code], whole[code] = marks, nil, nil
			count = count + 1
		end
	end
	return count
end

-- Called once by each file of Locales/: Register(code, marks, builder), or Register(code, strings) for a plain table.
function Locale.Register(code, strings, builder)
	tables[code], builders[code], whole[code] = strings, builder, nil
	-- After Apply only a test reloads a file: it gets the whole language at once, and the language on screen stays.
	if applied then
		build(code)
		return
	end
	-- Follow the client while the files load, so that text asked for before ADDON_LOADED is already translated.
	local client = clientLocale()
	if (ALIASES[client] or client) == code then
		activeCode, active = code, build(code)
	end
end

-- Called once by each file of Locales/ of a folder loaded while playing: its strings join those of the core when the language
-- is built (English and the one on screen); of any other the builder is dropped, and the garbage collector frees it.
-- Returns whether they joined.
function Locale.Add(code, builder)
	if not whole[code] then return false end
	local own = tables[code]
	for key, text in pairs(builder()) do
		own[key] = text
		if code == activeCode then active[key] = text end   -- the same table, unless a test registered the file again
	end
	return true
end

function Locale.Active()
	return activeCode
end

-- The choices of the *Language* setting (SPEC-08 LOC-01): "auto", English, then every other registered language in
-- code order. Asked after the files of Locales/ have loaded.
function Locale.Choices()
	local codes = {}
	for code in pairs(tables) do
		if code ~= Locale.BASE then codes[#codes + 1] = code end
	end
	table.sort(codes)
	table.insert(codes, 1, Locale.BASE)
	table.insert(codes, 1, "auto")
	return codes
end

-- The name of a language in that language (LANGUAGE_NAME of its own file, never the active one), or its code.
function Locale.Name(code)
	local name = tables[code] and tables[code].LANGUAGE_NAME
	return type(name) == "string" and name or code
end

-- The review mark of a language (LOC-08): "source", "machine" or "reviewed"; nil when its file has none or a wrong one.
function Locale.Review(code)
	local review = tables[code] and rawget(tables[code], "LANGUAGE_REVIEW")
	return Locale.REVIEWS[review or ""] and review or nil
end

-- A string of a language's own file (never the active one), English when that file lacks it: the Language card writes
-- each language's name and machine note in that language.
function Locale.Text(code, key)
	local own = tables[code] and tables[code][key]
	if type(own) == "string" then return own end
	local base = tables[Locale.BASE] and build(Locale.BASE)[key]
	return type(base) == "string" and base or key
end

-- The client's language code with its alias applied (esMX -> esES): what UI/Theme.lua reads the client's script from.
function Locale.Client()
	local code = clientLocale()
	return ALIASES[code] or code
end

-- The registered table of a language, nil when it has no file; only its HEADER marks for a language that was not built
-- (neither English nor the one on screen, Locale.Release).
function Locale.Strings(code)
	return tables[code]
end

-- The keys asked for that English does not have.
function Locale.MissingKeys()
	local keys = {}
	for key in pairs(missing) do keys[#keys + 1] = tostring(key) end
	table.sort(keys)
	return keys
end
