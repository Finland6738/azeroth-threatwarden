-- Mock client, part 4b: the real advance widths of the addon's own fonts (ADR 0035, the SetFont fix). Reads the TrueType
-- files of AzerothThreatwarden/Media/Fonts (head, hhea, hmtx and a format 4 or 12 cmap) so that a text can be measured as the
-- client would measure it, instead of the flat 6 pt a character of Mock.TextWidth (SPEC-08 LOC-10).
--   Mock.realWidths = true               (run_tests.py --real-widths, or AZTW_REAL_WIDTHS=1) makes GetStringWidth use it
--   Mock.FontWidth(path, size, text)     the width in points of `text` in the addon's font at `path` (the path as the addon
--                                        writes it), nil when the path is not a file of the addon or cannot be read
-- A character the font lacks counts a whole em (as the checker of tools/check_fonts.py does). The game's own fonts are not
-- in the repository: they keep the flat model.
local Mock, H = ...

local PREFIX = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\"
local fonts = {}      -- path -> { em, advance(code) } or false

local function u16(d, at) local a, b = d:byte(at, at + 1); return a * 256 + b end
local function u32(d, at) local a, b, c, e = d:byte(at, at + 3); return ((a * 256 + b) * 256 + c) * 256 + e end

local function parse(d)
	local tables = {}
	for i = 0, u16(d, 5) - 1 do
		local at = 13 + i * 16
		tables[d:sub(at, at + 3)] = u32(d, at + 8) + 1
	end
	if not (tables.head and tables.hhea and tables.hmtx and tables.cmap) then return false end
	local em = u16(d, tables.head + 18)
	local count = u16(d, tables.hhea + 34)
	local hmtx = tables.hmtx
	local function advanceOfGlyph(g)
		if g >= count then g = count - 1 end
		return u16(d, hmtx + g * 4)
	end
	-- the unicode subtable: platform 3 encoding 10 (format 12) or 1 (format 4), or platform 0
	local cmap, best = tables.cmap, nil
	for i = 0, u16(d, cmap + 2) - 1 do
		local at = cmap + 4 + i * 8
		local platform, encoding, offset = u16(d, at), u16(d, at + 2), u32(d, at + 4)
		local format = u16(d, cmap + offset)
		if (platform == 3 and encoding == 10 and format == 12) or ((platform == 3 and encoding == 1 or platform == 0)
			and format == 4 and not best) then
			best = { at = cmap + offset, format = format }
			if format == 12 then break end
		end
	end
	if not best then return false end
	local function glyph(code)
		local t = best.at
		if best.format == 12 then
			local lo, hi = 0, u32(d, t + 12) - 1
			while lo <= hi do
				local mid = math.floor((lo + hi) / 2)
				local g = t + 16 + mid * 12
				local first, last = u32(d, g), u32(d, g + 4)
				if code < first then hi = mid - 1
				elseif code > last then lo = mid + 1
				else return u32(d, g + 8) + (code - first) end
			end
			return nil
		end
		if code > 0xFFFF then return nil end
		local segX2 = u16(d, t + 6)
		local ends, starts = t + 14, t + 16 + segX2
		local deltas, offsets = starts + segX2, starts + segX2 * 2
		for s = 0, segX2 / 2 - 1 do
			if code <= u16(d, ends + s * 2) then
				local first = u16(d, starts + s * 2)
				if code < first then return nil end
				local ro = u16(d, offsets + s * 2)
				local delta = u16(d, deltas + s * 2)
				if ro == 0 then return (code + delta) % 65536 end
				local g = u16(d, offsets + s * 2 + ro + (code - first) * 2)
				return g == 0 and nil or (g + delta) % 65536
			end
		end
		return nil
	end
	local cache = {}
	return { em = em, advance = function(code)
		local known = cache[code]
		if known ~= nil then return known end
		local g = glyph(code)
		local w = g and advanceOfGlyph(g) or em
		cache[code] = w
		return w
	end }
end

local function font(path)
	local known = fonts[path]
	if known ~= nil then return known end
	local name = path:match("^" .. PREFIX:gsub("%p", "%%%0") .. "([^\\]+%.ttf)$")
	local data = name and H.readFile("AzerothThreatwarden/Media/Fonts/" .. name)
	local ok, parsed = pcall(function() return data and parse(data) end)
	fonts[path] = ok and parsed or false
	return fonts[path]
end

function Mock.FontWidth(path, size, text)
	local f = type(path) == "string" and font(path)
	if not f then return nil end
	local sum = 0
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
		sum = sum + f.advance(code)
	end
	return sum * size / f.em
end

Mock.realWidths = H.realWidths == true
