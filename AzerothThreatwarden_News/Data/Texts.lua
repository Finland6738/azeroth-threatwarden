-- Texts: the words of the What's new popup, in 25 languages (M25.4, SPEC-13 §5.1). Lua 5.1. Threatwarden's own.
--
-- Every file of Locales/ registers its language the way the core's files do (LOC-11): its mark (LANGUAGE_REVIEW: "source" for
-- English, "machine" for a text written by an AI, "reviewed" for one a native speaker read) and a function that builds the rest.
-- Only English and the language on screen are built, when a text is first asked for; News.Release() lets the other builders go,
-- as the core does after the language is chosen. The language is the core's (`ns.Locale.Active()`: the one of the Language
-- setting): the folder never chooses one, and it never changes it. A text that is missing shows in English, and a key that English
-- lacks shows as itself (the same rule as the core's `L`).
--
--   News.Register(code, marks, builder)     called by each file of Locales/
--   News.Text(key)                          the text in the active language
--   News.L.KEY                              the same, as the core's `L` (the window writes `L.NEWS_TITLE`)
--   News.Strings(code)                      the whole table of a language, built; nil when it has no file (tests and tools)
--   News.Review(code)                       "source", "machine" or "reviewed"; nil without a file
--   News.Languages()                        the codes of the languages that have a file, in order
--   News.Release()                          lets go of every builder but English's and the active language's
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

local BASE = "enUS"
local files = {}    -- [code] = { marks = { LANGUAGE_REVIEW = ... }, build = function or nil, strings = table or nil }

function News.Register(code, marks, builder)
	files[code] = { marks = marks, build = builder }
end

function News.Strings(code)
	local file = files[code]
	if not file then return nil end
	if not file.strings and file.build then
		file.strings, file.build = file.build(), nil
	end
	return file.strings
end

function News.Review(code)
	local file = files[code]
	return file and file.marks and file.marks.LANGUAGE_REVIEW or nil
end

function News.Languages()
	local codes = {}
	for code in pairs(files) do codes[#codes + 1] = code end
	table.sort(codes)
	return codes
end

function News.Text(key)
	local own = News.Strings(ns.Locale.Active())
	local text = own and own[key]
	if text == nil then
		local base = News.Strings(BASE)
		text = base and base[key]
	end
	if text == nil then return key end
	return text
end

News.L = setmetatable({}, { __index = function(_, key) return News.Text(key) end })

function News.Release()
	local active = ns.Locale.Active()
	local count = 0
	for code, file in pairs(files) do
		if code ~= BASE and code ~= active and (file.build or file.strings) then
			file.build, file.strings = nil, nil
			count = count + 1
		end
	end
	return count
end
