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
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Locale = { BASE = "enUS" }
ns.Locale, ns.modules.Locale = Locale, Locale

local tables = {}          -- [code] = { KEY = "text" }
local missing = {}         -- keys with no English string, [key] = true (for /atw debug)
local active = {}          -- the table of the active language
local activeCode = Locale.BASE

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
		if text == nil then text = tables[Locale.BASE] and tables[Locale.BASE][key] end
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
	activeCode, active = code, tables[code] or {}
	return code
end

-- Called once by each file of Locales/.
function Locale.Register(code, strings)
	tables[code] = strings
	-- Follow the client while the files load, so that text asked for before ADDON_LOADED is already translated.
	local client = clientLocale()
	if (ALIASES[client] or client) == code then
		activeCode, active = code, strings
	end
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
	local base = tables[Locale.BASE] and tables[Locale.BASE][key]
	return type(base) == "string" and base or key
end

-- The client's language code with its alias applied (esMX -> esES): what UI/Theme.lua reads the client's script from.
function Locale.Client()
	local code = clientLocale()
	return ALIASES[code] or code
end

-- The registered table of a language, nil when it has no file.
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
