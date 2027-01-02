-- UI/Assets.lua and Media/ (docs/specs/ui-style.md 1, 3.4, 5): every file of the table exists and is what the table
-- says, the icon sheet matches tools/make_media.py, the fonts travel with their licences and the TOC shows the logo.

local function A() return AzerothThreatwarden.Assets end

local PREFIX = "Interface\\AddOns\\AzerothThreatwarden\\"

local function repoPath(path)
	eq(path:sub(1, #PREFIX), PREFIX, path)
	return "AzerothThreatwarden/" .. path:sub(#PREFIX + 1):gsub("\\", "/")
end

local function bytes(path)
	local data = readFile(repoPath(path))
	notNil(data, "missing file " .. path)
	return data
end

-- width, height, image type, bits per pixel and the descriptor of a TGA header
local function tga(data)
	local function u16(at) return data:byte(at) + data:byte(at + 1) * 256 end
	return u16(13), u16(15), data:byte(3), data:byte(17), data:byte(18)
end

local function powerOfTwo(n)
	while n % 2 == 0 do n = n / 2 end
	return n == 1
end

describe("the textures and logos", function()
	it("every one is an uncompressed 32-bit TGA with the size of the table, powers of two", function()
		local n = 0
		for _, group in ipairs({ A().textures, A().logos }) do
			for key, t in pairs(group) do
				local w, h, kind, bits = tga(bytes(t.path))
				eq(w, t.w, key); eq(h, t.h, key)
				eq(kind, 2, key .. " uncompressed true colour"); eq(bits, 32, key)
				truthy(powerOfTwo(w) and powerOfTwo(h), key)
				n = n + 1
			end
		end
		eq(n, 22)
	end)

	it("a 9-slice margin fits twice in its texture (the pill slices left and right)", function()
		for key, t in pairs(A().textures) do
			if t.slice then truthy(t.slice * 2 <= t.w, key) end
		end
		for _, r in ipairs({ 4, 8, 12, 18 }) do
			eq(A().textures["rr_fill_" .. r].slice, r)
			eq(A().textures["rr_ring_" .. r].slice, r)
		end
	end)

	it("the NEBULA logo follows the surface: the dark one on Nebula and Warden, the light one on Aurora", function()
		local Th = AzerothThreatwarden.Theme
		for id, expected in pairs({ nebula = "nebula_dark", warden = "nebula_dark", aurora = "nebula_light" }) do
			Th.Apply(id)
			eq(A().NebulaLogo(Th.IsDark()), A().logos[expected], id)
		end
	end)

	it("the TOC shows the addon's logo as its icon", function()
		eq(Mock.ns.addon and C_AddOns.GetAddOnMetadata("AzerothThreatwarden", "IconTexture"),
			(A().logos.logo_64.path:gsub("%.tga$", "")))
	end)

	-- The client answers true to SetTexture also for a file it does not have (azeroth-kit, fact G11, seen in the game): a
	-- count of refusals would always say 0, so there is none.
	it("says nothing about textures the client refuses, which it cannot tell", function()
		Mock.missingTextures[A().textures.circle.path] = true
		isNil(AzerothThreatwarden.Theme.Probes().texturesRefused)
		falsy(table.concat(AzerothThreatwarden.Theme.DebugLines(), "\n"):find("textures the client refused", 1, true))
	end)

	it("AllPaths lists every texture, logo and font once", function()
		local seen = {}
		for _, p in ipairs(A().AllPaths()) do
			falsy(seen[p], p); seen[p] = true
			bytes(p)
		end
		eq(#A().AllPaths(), 35)
		eq(#A().TexturePaths(), 22)
	end)
end)

describe("the fonts", function()
	it("every font file is a TrueType font and its family has its OFL text", function()
		local n = 0
		for key, f in pairs(A().fonts) do
			local data = bytes(f.path)
			eq(data:sub(1, 4), "\0\1\0\0", key)
			truthy(f.fallback == "FRIZQT" or f.fallback == "STANDARD", key)
			local family = f.path:match("([^\\]+)%-[^\\]+%.ttf$")
			local licence = readFile("AzerothThreatwarden/Media/Fonts/" .. family .. "-OFL.txt")
			notNil(licence, family)
			contains(licence:upper(), "SIL OPEN FONT LICENSE", family)
			n = n + 1
		end
		eq(n, 13)   -- Outfit 3, JetBrains Mono 2, Orbitron 1, Noto Sans 3, Noto Sans JP 2 (M19.2), Noto Sans KR and SC (ADR 0035)
	end)
end)

describe("the icon sheet", function()
	local function names()
		local source = readFile("tools/make_media.py")
		local list = source:match("ICON_NAMES = (%b[])")
		notNil(list)
		local out = {}
		for name in list:gmatch('"([%w_%-]+)"') do out[#out + 1] = name end
		return out
	end

	it("has the names of tools/make_media.py, in the same order", function()
		deepEq(A().icons, names())
	end)

	it("has the icons of ui-style 3.4", function()
		for _, name in ipairs({ "state-safe", "state-warning", "state-danger", "state-unknown", "state-ward", "lock", "unlock",
			"tank",
			"trend-up", "trend-down", "trend-flat", "predict", "stale", "cross", "check", "chevron" }) do
			notNil(A().IconCoords(name), name)
		end
		isNil(A().IconCoords("nope"))
		eq(A().IconText("nope"), "")
		contains(A().IconText("tank", 10), "Media\\icons.tga:10:10")
	end)

	it("has the dragon of Azeroth Accord, with its provenance in make_media.py (M14.5, ADR 0012)", function()
		notNil(A().IconCoords("dragon"))
		local source = readFile("tools/make_media.py")
		contains(source, "DRAGON_SHAPE")
		contains(source, "ported from Azeroth Accord (tools/make_icons.py")
		for _, name in ipairs({ "dragon", "skull", "star", "eye", "crown" }) do notNil(A().IconCoords(name), name) end
		contains(readFile("docs/third-party.md"), "dragon")
	end)

	-- the alpha of one cell of the sheet, as a string, whatever the row order of the file
	local function cell(data, name)
		local sheet = A().textures.icons
		local l, _, t = A().IconCoords(name)
		local x0, y0 = l * sheet.w, t * sheet.h
		local _, _, _, _, descriptor = tga(data)
		local topDown = math.floor(descriptor / 32) % 2 == 1
		local out = {}
		for y = y0, y0 + sheet.cell - 1 do
			local row = topDown and y or (sheet.h - 1 - y)
			local at = 18 + data:byte(1) + (row * sheet.w + x0) * 4
			for x = 0, sheet.cell - 1 do out[#out + 1] = data:sub(at + x * 4 + 4, at + x * 4 + 4) end
		end
		return table.concat(out)
	end

	it("every icon is drawn, and the five state icons are five different shapes (ST-04)", function()
		local data = bytes(A().textures.icons.path)
		local blank = string.rep("\0", 256)
		for _, name in ipairs(A().icons) do ne(cell(data, name), blank, name) end
		local shapes = {}
		for _, name in ipairs({ "state-safe", "state-warning", "state-danger", "state-unknown", "state-ward" }) do
			local c = cell(data, name)
			for other, o in pairs(shapes) do
				local differ = 0
				for i = 1, #c do
					if math.abs(c:byte(i) - o:byte(i)) > 127 then differ = differ + 1 end
				end
				truthy(differ >= 30, name .. " and " .. other .. " differ in " .. differ .. " pixels")
			end
			shapes[name] = c
		end
	end)
end)

describe("the arcs behind the camera (M22.3, SPEC-11 §11.4)", function()
	it("are two cells, drawn in their top rows only, of two different shapes, with their origin written", function()
		local sheet = A().textures.direction
		local data = bytes(sheet.path)
		local _, _, _, _, descriptor = tga(data)
		local topDown = math.floor(descriptor / 32) % 2 == 1
		local function alpha(x, y)
			local row = topDown and y or (sheet.h - 1 - y)
			return data:byte(18 + data:byte(1) + (row * sheet.w + x) * 4 + 4)
		end
		local list = readFile("tools/make_media.py"):match("BEHIND_NAMES = (%b[])")
		local names = {}
		for name in list:gmatch('"behind%-(%a+)"') do names[#names + 1] = name end
		deepEq(A().behind, names)
		local count = {}
		for i, state in ipairs(names) do
			local l, r, t, b = A().BehindCoords(state)
			eq(l, (i - 1) / 2); eq(r, i / 2); eq(t, 0); eq(b, 40 / 64)
			local inside, outside = 0, 0
			for y = 0, sheet.h - 1 do
				for x = (i - 1) * sheet.cell, i * sheet.cell - 1 do
					if alpha(x, y) > 127 then
						if y < sheet.arc then inside = inside + 1 else outside = outside + 1 end
					end
				end
			end
			truthy(inside > 100, state)
			eq(outside, 0, state)
			count[state] = inside
		end
		truthy(count.may > 2 * count.careful, "the thick arc of May pull against the thin one of Careful")
		isNil(A().BehindCoords("far"))
		-- only *May pull* has the dot under the middle of its arc
		truthy(alpha(128 + 64, 34) > 200)
		truthy(alpha(64, 34) < 50)
		contains(readFile("docs/third-party.md"), "direction.tga")
	end)
end)

describe("the call icon sheet (M18.3, SPEC-10 §16.9)", function()
	local function order() return AzerothThreatwarden.CallIcons.ORDER end

	-- the alpha of one call icon, row by row from the top, as numbers (32 x 32)
	local function alpha(data, id)
		local sheet = A().textures.call_icons
		local l, _, t = A().CallIconCoords(id)
		local x0, y0 = l * sheet.w, t * sheet.h
		local _, _, _, _, descriptor = tga(data)
		local topDown = math.floor(descriptor / 32) % 2 == 1
		local out = {}
		for y = y0, y0 + sheet.cell - 1 do
			local row = topDown and y or (sheet.h - 1 - y)
			local at = 18 + data:byte(1) + (row * sheet.w + x0) * 4
			for x = 0, sheet.cell - 1 do out[#out + 1] = data:byte(at + x * 4 + 4) end
		end
		return out
	end

	-- the same icon at 16 x 16, each pixel the mean of four: the size of the Dungeon Focus
	local function halved(a)
		local out = {}
		for y = 0, 15 do
			for x = 0, 15 do
				local i = y * 2 * 32 + x * 2 + 1
				out[#out + 1] = (a[i] + a[i + 1] + a[i + 32] + a[i + 33]) / 4
			end
		end
		return out
	end

	local function differ(a, b)
		local n = 0
		for i = 1, #a do
			if math.abs(a[i] - b[i]) > 127 then n = n + 1 end
		end
		return n
	end

	it("has the ids of the glossary, in its order, in UI/Assets.lua and tools/make_media.py", function()
		deepEq(A().callIcons, order())
		local list = readFile("tools/make_media.py"):match("CALL_ICON_NAMES = (%b[])")
		notNil(list)
		local names = {}
		for name in list:gmatch('"([%w_%-]+)"') do names[#names + 1] = name end
		deepEq(names, order())
		eq(#order(), 12, "SPEC-09 Q102")
		local seen = {}
		for _, id in ipairs(order()) do
			falsy(seen[id], id); seen[id] = true
			truthy(id:match("^%l+$"), id)
		end
	end)

	it("gives every icon its own cell inside the sheet, none for an unknown id", function()
		local sheet = A().textures.call_icons
		eq(sheet.cell, 32)
		local seen = {}
		for _, id in ipairs(order()) do
			local l, r, t, b = A().CallIconCoords(id)
			notNil(l, id)
			truthy(l >= 0 and r <= 1 and t >= 0 and b <= 1, id)
			eq((r - l) * sheet.w, sheet.cell, id); eq((b - t) * sheet.h, sheet.cell, id)
			falsy(seen[l .. ":" .. t], id); seen[l .. ":" .. t] = true
		end
		isNil(A().CallIconCoords("nope"))
		isNil(A().CallIconCoords("dragon"), "a classification icon is not a call icon")
		isNil(A().IconCoords("flame"), "and a call icon is not in the other sheet")
	end)

	it("draws every icon, with an empty pixel all around its cell", function()
		local data = bytes(A().textures.call_icons.path)
		for _, id in ipairs(order()) do
			local a = alpha(data, id)
			local solid = 0
			for y = 0, 31 do
				for x = 0, 31 do
					local v = a[y * 32 + x + 1]
					if v > 127 then solid = solid + 1 end
					if x == 0 or x == 31 or y == 0 or y == 31 then eq(v, 0, id .. " edge " .. x .. " " .. y) end
				end
			end
			-- a bold silhouette: legible small (a thin line drawing would vanish at 12 points)
			truthy(solid >= 180 and solid <= 700, id .. " covers " .. solid .. " pixels of 1024")
		end
	end)

	it("draws shapes that stay apart at 16 pixels, from each other and from the classification icons", function()
		local data, icons = bytes(A().textures.call_icons.path), bytes(A().textures.icons.path)
		local others = {}
		local sheet = A().textures.icons
		local _, _, _, _, descriptor = tga(icons)
		local topDown = math.floor(descriptor / 32) % 2 == 1
		for _, name in ipairs({ "dragon", "skull", "crown", "star", "eye" }) do   -- SPEC-10 §6, D50
			local l, _, t = A().IconCoords(name)
			local x0, y0, out = l * sheet.w, t * sheet.h, {}
			for y = y0, y0 + 15 do
				local row = topDown and y or (sheet.h - 1 - y)
				local at = 18 + icons:byte(1) + (row * sheet.w + x0) * 4
				for x = 0, 15 do out[#out + 1] = icons:byte(at + x * 4 + 4) end
			end
			others[name] = out
		end
		local seen = {}
		for _, id in ipairs(order()) do
			local shape = halved(alpha(data, id))
			for other, o in pairs(others) do
				truthy(differ(shape, o) >= 30, id .. " and " .. other .. ": " .. differ(shape, o))
			end
			for other, o in pairs(seen) do
				truthy(differ(shape, o) >= 30, id .. " and " .. other .. ": " .. differ(shape, o))
			end
			seen[id] = shape
		end
	end)

	it("is the addon's own art: its own file, drawn from code, with its source written down", function()
		eq(A().textures.call_icons.path:sub(1, #PREFIX), PREFIX)
		-- the plates draw the game's raid markers (M14.5) from the game's texture; the call icons never touch it
		for _, name in ipairs({ "AzerothThreatwarden/Data/CallIcons.lua", "AzerothThreatwarden/UI/Assets.lua" }) do
			falsy(readFile(name):find("RaidTargeting", 1, true), name)
		end
		contains(readFile("docs/third-party.md"), "call_icons.tga")
		contains(readFile("tools/make_media.py"), "def draw_call_icon")
	end)
end)

describe("the glossary of the manual matches the locales (M18.6)", function()
	-- | <number> | <name> | <shape> | in English
	for code, page in pairs({ enUS = "docs/wiki/Plateswarden.md" }) do -- the wiki is in English only (ADR 0028)
		it("in " .. page, function()
			Mock.WholeLocales()
			local strings = AzerothThreatwarden.Locale.Strings(code)
			local names = {}
			for number, name in readFile(page):gmatch("\n| (%d+) | ([^|]-) |") do names[tonumber(number)] = name end
			local order = AzerothThreatwarden.CallIcons.ORDER
			eq(#names, #order)
			for i, id in ipairs(order) do eq(names[i], strings["CALL_ICON_" .. id:upper()], id) end
		end)
	end
end)
