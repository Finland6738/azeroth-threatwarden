-- Texts: the words of the legend, in 25 languages (M18.15). Lua 5.1. Threatwarden's own, the same way as
-- AzerothThreatwarden_News/Data/Texts.lua (kept apart: the two folders are loaded and unticked on their own).
--
-- Every file of Locales/ registers its language: its mark (LANGUAGE_REVIEW: "source" for English, "machine" for a text
-- written by an AI, "reviewed" for one a native speaker read) and a function that builds the rest. Only English and the
-- language on screen are built; the other builders are dropped once the page is made. The language is the core's
-- (`ns.Locale.Active()`): the folder never chooses one. A text that is missing shows in English, and a key that English
-- lacks shows as itself (the rule of the core's `L`).
--
--   Legend.Register(code, marks, builder)   called by each file of Locales/
--   Legend.Text(key)                        the text in the active language
--   Legend.Strings(code)                    the whole table of a language, built; nil when it has no file
--   Legend.Review(code)                     "source", "machine" or "reviewed"; nil without a file
--   Legend.Languages()                      the codes of the languages that have a file, in order
--   Legend.Release()                        lets go of every builder but English's and the active language's
local _, Legend = ...
local ns = Legend.ns
if not ns then return end   -- refused by the core (Module.lua)

local BASE = "enUS"
local files = {}    -- [code] = { marks = { LANGUAGE_REVIEW = ... }, build = function or nil, strings = table or nil }

function Legend.Register(code, marks, builder)
	files[code] = { marks = marks, build = builder }
end

function Legend.Strings(code)
	local file = files[code]
	if not file then return nil end
	if not file.strings and file.build then
		file.strings, file.build = file.build(), nil
	end
	return file.strings
end

function Legend.Review(code)
	local file = files[code]
	return file and file.marks and file.marks.LANGUAGE_REVIEW or nil
end

function Legend.Languages()
	local codes = {}
	for code in pairs(files) do codes[#codes + 1] = code end
	table.sort(codes)
	return codes
end

function Legend.Text(key)
	local own = Legend.Strings(ns.Locale.Active())
	local text = own and own[key]
	if text == nil then
		local base = Legend.Strings(BASE)
		text = base and base[key]
	end
	if text == nil then return key end
	return text
end

function Legend.Release()
	local active = ns.Locale.Active()
	for code, file in pairs(files) do
		if code ~= BASE and code ~= active then file.build, file.strings = nil, nil end
	end
end
