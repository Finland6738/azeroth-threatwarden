-- TextScript: which font draws a text (ADR 0035, SPEC-08 §11.2 LOC-12). Lua 5.1; no game data and no UI.
-- Names of players, pets and mobs come from the game in the language of the client or of the player who wrote them: a
-- Russian, Korean or Chinese name in a Latin interface used to be a row of boxes, because the fonts follow the interface,
-- never the text. This module reads the UTF-8 code points of a readable string and answers the script whose font draws
-- it; UI/Theme.lua turns the answer into a font object (Theme.NameFont, Theme.SetNameText).
--   "latin"   plain Latin that Outfit draws: ASCII, Latin-1 and the Latin Extended letters Outfit has (Polish, Czech...)
--   "noto"    a letter Outfit lacks that Noto Sans has: the rest of Latin Extended, Romanian, Vietnamese, Greek, Cyrillic
--   "kana"    hiragana or katakana (Noto Sans JP)
--   "hangul"  Hangul (Noto Sans KR, which also draws Cyrillic and ASCII; it has no Greek and little Latin Extended)
--   "han"     Han characters (Noto Sans SC: the 6763 hanzi of GB 2312; a rarer character stays a box), and CJK punctuation
--             alone
--   "kanahan" kana and Han in one text: Noto Sans SC draws the kanji and most of the kana but not the long-sound mark
--             and the iteration marks, Noto Sans JP the kana and only a few kanji; UI/Theme.lua chooses
-- A WoW font is one file, with no fallback to another file inside a text: a text that mixes scripts is drawn with the
-- font of the script that comes first in this list (Hangul, kana with Han, kana, Han, noto, latin), and a letter that
-- font lacks stays a box. Mixes that cannot be drawn whole: Hangul with Greek or with Cyrillic outside the Russian
-- alphabet (Ukrainian ґ є і ї), Han with Vietnamese, kana with Cyrillic, Greek or Vietnamese, anything with Arabic,
-- Hebrew, Thai or an emoji (no font of the addon has them; they are neutral and never change the answer).
-- The table below is made from the fonts themselves and checked by tools/check_fonts.py (every Latin letter Outfit has,
-- every one Noto Sans has and Outfit lacks, kana, Hangul; for Han the 6763 hanzi of GB 2312): `python -X utf8
-- tools/check_fonts.py --ranges` prints it again. ASCII is not in it.
-- Cost: a text with no byte above 127 is one string.find; anything else is decoded once and the answer is kept per
-- text in a bounded cache (CACHE_MAX), which is emptied whole when it is full; nothing is allocated after the warm-up.
-- A secret value is never inspected (ARC-11): it answers "latin" and the caller keeps the present font. A malformed
-- UTF-8 string never raises: a byte that does not start a sequence, or whose continuation is missing, counts as one
-- neutral character.
local ADDON_NAME, ns = ...
ns = ns or {}

local TextScript = {}
ns.TextScript = TextScript
if ns.addon then ns.addon.TextScript = TextScript end   -- also reachable from tests

local type, byte, find, floor = type, string.byte, string.find, math.floor

TextScript.CACHE_MAX = 256     -- texts kept
TextScript.KEY_MAX = 128       -- a longer text is read every time (a sentence with numbers would only fill the cache)
TextScript.READ_MAX = 1024     -- the bytes of a text that are read

-- The ranges, packed (7 bytes each: first and last code point on three bytes, big-endian, then a letter for the class:
-- l latin, n noto, k kana, g hangul, h han, c cjk punctuation and full-width forms of CJK, drawn by all three CJK fonts),
-- sorted, no overlap. A packed string weighs a tenth of a table of tables, and the addon's memory at load has a budget.
-- `python -X utf8 tools/check_fonts.py --ranges` prints it again from the fonts, with the ranges written out; the check
-- fails when this string is not the one the fonts give.
-- The ranges, written out (U+first-last class), as tools/check_fonts.py --ranges prints them:
-- 00A0-00AC latin   00AD-00AD noto   00AE-0107 latin   0108-0109 noto
-- 010A-0113 latin   0114-0115 noto   0116-011B latin   011C-011D noto
-- 011E-0123 latin   0124-0125 noto   0126-0127 latin   0128-0129 noto
-- 012A-012B latin   012C-012D noto   012E-0133 latin   0134-0135 noto
-- 0136-0137 latin   0138-0138 noto   0139-013E latin   013F-0140 noto
-- 0141-0148 latin   0149-0149 noto   014A-014D latin   014E-014F noto
-- 0150-015B latin   015C-015D noto   015E-0161 latin   0162-0163 noto
-- 0164-0165 latin   0166-0169 noto   016A-017E latin   017F-024F noto
-- 0300-0377 noto   037A-037F noto   0384-038A noto   038C-038C noto
-- 038E-03A1 noto   03A3-03E1 noto   03F0-052F noto   1100-11FF hangul
-- 1E00-1EFF noto   2000-2012 noto   2013-2014 latin   2015-2017 noto
-- 2018-2019 latin   201A-201B noto   201C-201D latin   201E-2021 noto
-- 2022-2022 latin   2023-2025 noto   2026-2026 latin   2027-2064 noto
-- 2066-206F noto   20A0-20AB noto   20AC-20AC latin   20AD-20C0 noto
-- 2190-2193 latin   2212-2212 latin   3000-303F cjk   3041-3096 kana
-- 3099-30FF kana   3131-318E hangul   31F0-31FF kana   3400-4DBF han
-- 4E00-9FFF han   AC00-D7A3 hangul   F900-FAFF han   FF01-FF60 cjk
-- 20000-2FA1F han
TextScript.PACKED = "\000\000\160\000\000\172l\000\000\173\000\000\173n\000\000\174\000\001\007l\000\001\008\000\001\009n\000\001\010\000\001\019l\000\001\020\000\001\021n\000\001\022\000\001\027l\000\001\028\000\001\029n\000\001\030\000\001\035l\000\001\036\000\001\037n\000\001\038\000\001\039l\000\001\040\000\001\041n\000\001\042\000\001\043l\000\001\044\000\001\045n\000\001\046\000\001\051l\000\001\052\000\001\053n\000\001\054\000\001\055l\000\001\056\000\001\056n\000\001\057\000\001\062l\000\001\063\000\001\064n\000\001\065\000\001\072l\000\001\073\000\001\073n\000\001\074\000\001\077l\000\001\078\000\001\079n\000\001\080\000\001\091l\000\001\092\000\001\093n\000\001\094\000\001\097l\000\001\098\000\001\099n\000\001\100\000\001\101l\000\001\102\000\001\105n\000\001\106\000\001\126l\000\001\127\000\002\079n\000\003\000\000\003\119n\000\003\122\000\003\127n\000\003\132\000\003\138n\000\003\140\000\003\140n\000\003\142\000\003\161n\000\003\163\000\003\225n\000\003\240\000\005\047n\000\017\000\000\017\255g\000\030\000\000\030\255n\000\032\000\000\032\018n\000\032\019\000\032\020l\000\032\021\000\032\023n\000\032\024\000\032\025l\000\032\026\000\032\027n\000\032\028\000\032\029l\000\032\030\000\032\033n\000\032\034\000\032\034l\000\032\035\000\032\037n\000\032\038\000\032\038l\000\032\039\000\032\100n\000\032\102\000\032\111n\000\032\160\000\032\171n\000\032\172\000\032\172l\000\032\173\000\032\192n\000\033\144\000\033\147l\000\034\018\000\034\018l\000\048\000\000\048\063c\000\048\065\000\048\150k\000\048\153\000\048\255k\000\049\049\000\049\142g\000\049\240\000\049\255k\000\052\000\000\077\191h\000\078\000\000\159\255h\000\172\000\000\215\163g\000\249\000\000\250\255h\000\255\001\000\255\096c\002\000\000\002\250\031h"
TextScript.CLASSES = { [108] = "latin", [110] = "noto", [107] = "kana", [103] = "hangul", [104] = "han", [99] = "cjk" }

local PACKED, CLASSES = TextScript.PACKED, TextScript.CLASSES
local COUNT = #PACKED / 7

-- The class of a code point above 127: "latin", "noto", "kana", "hangul", "han", "cjk", or nil (no font of the addon).
local function classOf(cp)
	local lo, hi = 1, COUNT
	while lo <= hi do
		local mid = floor((lo + hi) / 2)
		local f1, f2, f3, l1, l2, l3, class = byte(PACKED, mid * 7 - 6, mid * 7)
		if cp < f1 * 65536 + f2 * 256 + f3 then hi = mid - 1
		elseif cp > l1 * 65536 + l2 * 256 + l3 then lo = mid + 1
		else return CLASSES[class] end
	end
	return nil
end
TextScript.ClassOf = classOf

local cache, cached = {}, 0

local function read(text, limit)
	local n = #text
	if n > limit then n = limit end
	local noto, kana, han, cjk = false, false, false, false
	local i = 1
	while i <= n do
		local b = byte(text, i)
		local cp = nil
		if b < 0x80 then
			i = i + 1
		elseif b >= 0xC2 and b <= 0xDF then
			local b2 = byte(text, i + 1)
			if b2 and b2 >= 0x80 and b2 <= 0xBF then cp = (b - 0xC0) * 64 + (b2 - 0x80); i = i + 2 else i = i + 1 end
		elseif b >= 0xE0 and b <= 0xEF then
			local b2, b3 = byte(text, i + 1, i + 2)
			if b2 and b3 and b2 >= 0x80 and b2 <= 0xBF and b3 >= 0x80 and b3 <= 0xBF then
				cp = (b - 0xE0) * 4096 + (b2 - 0x80) * 64 + (b3 - 0x80); i = i + 3
			else
				i = i + 1
			end
		elseif b >= 0xF0 and b <= 0xF4 then
			local b2, b3, b4 = byte(text, i + 1, i + 3)
			if b2 and b3 and b4 and b2 >= 0x80 and b2 <= 0xBF and b3 >= 0x80 and b3 <= 0xBF and b4 >= 0x80 and b4 <= 0xBF then
				cp = (b - 0xF0) * 262144 + (b2 - 0x80) * 4096 + (b3 - 0x80) * 64 + (b4 - 0x80); i = i + 4
			else
				i = i + 1
			end
		else
			i = i + 1   -- a continuation byte alone, an overlong lead or a byte that is never in UTF-8
		end
		if cp then
			local class = classOf(cp)
			if class == "hangul" then return "hangul"
			elseif class == "han" then han = true
			elseif class == "kana" then kana = true
			elseif class == "noto" then noto = true
			elseif class == "cjk" then cjk = true end
		end
	end
	if kana and han then return "kanahan" end
	if kana then return "kana" end
	if han or cjk then return "han" end
	if noto then return "noto" end
	return "latin"
end

-- The script whose font draws `text`: "latin", "noto", "kana", "hangul", "han" or "kanahan". Anything that is not a
-- readable string (a number, nil, a secret value) answers "latin". `limit` (bytes to read, default READ_MAX) is for a
-- long text read once, like the text of an export: its answer is not kept.
function TextScript.Of(text, limit)
	if type(text) ~= "string" then return "latin" end
	local Compat = ns.Compat
	if Compat and Compat.IsSecret and Compat.IsSecret(text) then return "latin" end
	if not find(text, "[\128-\255]") then return "latin" end
	return TextScript.OfReadable(text, limit)
end

-- The same for a text the caller has already found to be a string that is not secret and has a byte above 127 (the
-- check of the secret is not cheap, and UI/Theme.lua makes it once for the text it writes).
function TextScript.OfReadable(text, limit)
	local known = not limit and cache[text]
	if known then return known end
	local script = read(text, limit or TextScript.READ_MAX)
	if not limit and #text <= TextScript.KEY_MAX then
		if cached >= TextScript.CACHE_MAX then
			for key in pairs(cache) do cache[key] = nil end
			cached = 0
		end
		cache[text] = script
		cached = cached + 1
	end
	return script
end

-- Whether `text` has no byte above 127 (the font of the interface draws it): false for anything else, a secret too.
function TextScript.IsPlain(text)
	if type(text) ~= "string" then return false end
	local Compat = ns.Compat
	if Compat and Compat.IsSecret and Compat.IsSecret(text) then return false end
	return not find(text, "[\128-\255]")
end

-- How many texts the cache holds (the tests).
function TextScript.Cached() return cached end

-- Empties the cache (the tests).
function TextScript.Reset()
	for key in pairs(cache) do cache[key] = nil end
	cached = 0
end
