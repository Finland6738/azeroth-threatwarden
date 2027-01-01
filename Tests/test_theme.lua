-- UI/Theme.lua and UI/Motion.lua (docs/specs/ui-style.md 2 and 4; ADR 0015): the three themes with the same tokens,
-- the Warden values and the contrast table of the specification, the four state tokens (ST-01..ST-05), the change of
-- theme without /reload, the saved look, fonts, shapes and animations.

local function A() return AzerothThreatwarden end
local function Th() return A().Theme end
local function C() return Mock.ns.Config end
local function Mo() return A().Motion end

local THEMES = { "nebula", "aurora", "warden" }
local SURFACES = { "bg", "surface-1", "surface-2", "surface-3", "raised" }
local STATES = { "state-safe", "state-warning", "state-danger", "state-unknown", "state-ward" }

-- WCAG 2.x
local function luminance(token, theme)
	local r, g, b = Th().Color(token, theme)
	local function lin(c) if c <= 0.04045 then return c / 12.92 end return ((c + 0.055) / 1.055) ^ 2.4 end
	return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
end
local function contrast(a, b, theme)
	local l1, l2 = luminance(a, theme), luminance(b, theme)
	if l1 < l2 then l1, l2 = l2, l1 end
	return (l1 + 0.05) / (l2 + 0.05)
end
-- the worst contrast of the inks on the surfaces, rounded to two decimals as the specification writes it
local function worst(inks, surfaces, theme)
	local low
	for _, ink in ipairs(inks) do
		for _, surface in ipairs(surfaces) do
			local c = contrast(ink, surface, theme)
			low = low and math.min(low, c) or c
		end
	end
	return math.floor(low * 100 + 0.5) / 100
end

local function hexOf(token, theme)
	local r, g, b = Th().Color(token, theme)
	return string.format("#%02X%02X%02X", r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5)
end

local function spec() return readFile("docs/specs/ui-style.md") end

local function near3(region, token, theme)
	local r, g, b = region:GetVertexColor()
	local er, eg, eb = Th().Color(token, theme)
	near(r, er, 1e-6, token); near(g, eg, 1e-6, token); near(b, eb, 1e-6, token)
end

describe("the themes", function()
	it("are Nebula (default), Aurora and Warden, the ones Config accepts", function()
		deepEq(Th().List(), THEMES)
		deepEq(Mock.ns.Config.THEMES, THEMES)
		eq(Th().DEFAULT, "nebula")
		eq(Th().Name("warden"), "Warden")
		falsy(Th().Has("accord"))
		truthy(Th().themes.nebula.dark); truthy(Th().themes.warden.dark); falsy(Th().themes.aurora.dark)
	end)

	it("define every token, and nothing else", function()
		local allowed = { name = true, dark = true }
		for _, token in ipairs(Th().TOKENS) do allowed[token] = true end
		for _, role in ipairs(Th().ACTIVE_TOKENS) do allowed[role] = true end   -- the roles of what is on (ui-style 4.6)
		for _, id in ipairs(THEMES) do
			for _, token in ipairs(Th().TOKENS) do
				local c = Th().themes[id][token]
				notNil(c, id .. " " .. token)
				for i = 1, 4 do truthy(c[i] >= 0 and c[i] <= 1, id .. " " .. token) end
			end
			for key in pairs(Th().themes[id]) do truthy(allowed[key], id .. " has the extra key " .. key) end
		end
	end)

	it("an unknown token is magenta, so a typo shows", function()
		deepEq({ Th().Color("nope") }, { 1, 0, 1, 1 })
	end)

	it("Warden has exactly the values of the table of ui-style 4.1", function()
		local section = spec():match("### 4%.1.-\n### 4%.2")
		notNil(section)
		local found = 0
		for token, value in section:gmatch("\n| `([%w%-]+)` | `(#%x%x%x%x%x%x)` |") do
			eq(hexOf(token, "warden"), value, token); found = found + 1
		end
		for token, r, g, b, a in section:gmatch("\n| `([%w%-]+)` | `rgba%((%d+),(%d+),(%d+),([%.%d]+)%)` |") do
			local cr, cg, cb, ca = Th().Color(token, "warden")
			near(cr, r / 255, 1e-6, token); near(cg, g / 255, 1e-6, token); near(cb, b / 255, 1e-6, token)
			near(ca, tonumber(a), 1e-6, token); found = found + 1
		end
		eq(found, 18, "one row for each single token")
		-- the rows that name several tokens
		for token, value in pairs({ ["text-1"] = "#EFE8D8", ["text-2"] = "#CFC5AE", ["text-3"] = "#A8A18D",
			neon = "#9BEBC0", ["neon-core"] = "#4FA37C", ok = "#5CCB8D", warn = "#F2B33D", err = "#FC7C6B",
			["grad-1"] = "#D9B57A", ["grad-2"] = "#A8D9A0", ["grad-3"] = "#5FAE86", ["grad-4"] = "#1F6B5C",
			["secondary-container"] = "#4A3D24", ["on-secondary-container"] = "#F3E4C3" }) do
			contains(section, value, token)
			eq(hexOf(token, "warden"), value, token)
		end
	end)

	it("meet the contrast rules of ui-style 4.3 in Warden, with the numbers the specification writes", function()
		local text = { "text-1", "text-2" }
		eq(worst(text, SURFACES, "warden"), 7.00)
		eq(worst({ "text-1" }, SURFACES, "warden"), 9.83)
		eq(worst({ "text-3" }, { "bg", "surface-1", "surface-2" }, "warden"), 6.04)
		eq(worst({ "text-3" }, SURFACES, "warden"), 4.65)
		eq(worst({ "accent-text" }, { "bg", "surface-1", "surface-2" }, "warden"), 8.04)
		eq(worst({ "on-accent" }, { "accent" }, "warden"), 6.99)
		eq(worst({ "on-accent" }, { "accent-hover" }, "warden"), 9.31)
		eq(worst({ "err" }, { "surface-1" }, "warden"), 6.79)
		eq(worst({ "ok" }, { "surface-1" }, "warden"), 8.56)
		eq(worst({ "warn" }, { "surface-1" }, "warden"), 9.31)
		eq(worst({ "err" }, { "raised" }, "warden"), 4.70)
		eq(worst({ "ok" }, { "raised" }, "warden"), 5.93)
		eq(worst({ "warn" }, { "raised" }, "warden"), 6.45)
		eq(worst({ "accent" }, { "bg" }, "warden"), 7.38)
	end)

	it("are readable in every theme: text 4.5:1, the muted one too, and non-text 3:1", function()
		for _, id in ipairs(THEMES) do
			truthy(worst({ "text-1", "text-2" }, SURFACES, id) >= 4.5, id)
			truthy(worst({ "text-3" }, SURFACES, id) >= 4.5, id)
			truthy(worst({ "accent-text" }, { "bg", "surface-1", "surface-2" }, id) >= 4.5, id)
			truthy(worst({ "on-accent" }, { "accent" }, id) >= 4.5, id)
			truthy(worst({ "accent" }, { "bg" }, id) >= 3, id)
		end
	end)
end)

describe("the state tokens (ui-style 4.2)", function()
	it("are green, amber, red, grey-blue and mauve, with a dark ink", function()
		eq(hexOf("state-safe"), "#299159"); eq(hexOf("state-warning"), "#B07309")
		eq(hexOf("state-danger"), "#E5473C"); eq(hexOf("state-unknown"), "#6F819A")
		eq(hexOf("state-ward"), "#9474A3")
		eq(hexOf("on-state"), "#0A0F14")
	end)

	it("live outside the themes and are the same in every theme (ST-01)", function()
		for _, token in ipairs({ "state-safe", "state-warning", "state-danger", "state-unknown", "state-ward", "on-state" }) do
			notNil(Th().STATE[token], token)
			local first
			for _, id in ipairs(THEMES) do
				isNil(Th().themes[id][token], id .. " must not define " .. token)
				first = first or hexOf(token, id)
				eq(hexOf(token, id), first, id)
			end
		end
	end)

	it("each state has its own icon and word (ST-02), anything else is unknown", function()
		deepEq(Th().STATE_ORDER, { "safe", "ward", "warning", "danger", "unknown" })
		local icons, words = {}, {}
		for _, id in ipairs(Th().STATE_ORDER) do
			local def = Th().State(id)
			notNil(A().Assets.IconCoords(def.icon), id)
			falsy(icons[def.icon]); icons[def.icon] = true
			local word = A().L[def.labelKey]
			ne(word, def.labelKey); falsy(words[word]); words[word] = true
		end
		eq(Th().State("panic"), Th().STATES.unknown)
		eq(Th().State(nil), Th().STATES.unknown)
	end)

	it("the word reads on its fill in every state: 4.5:1, with the numbers of the specification", function()
		local expected = { 4.85, 4.86, 4.85, 4.84, 4.84 }
		for i, token in ipairs(STATES) do eq(worst({ "on-state" }, { token }), expected[i], token) end
	end)

	it("the fills show on every surface of every theme: 3:1 (ST-03), with the numbers of the specification", function()
		local expected = {
			nebula = { 3.95, 3.96, 3.96, 3.95, 3.95 }, aurora = { 3.23, 3.23, 3.23, 3.24, 3.24 },
			warden = { 3.02, 3.03, 3.03, 3.02, 3.02 },
		}
		for _, id in ipairs(THEMES) do
			for i, token in ipairs(STATES) do
				local c = worst({ token }, SURFACES, id)
				truthy(c >= 3, id .. " " .. token)
				eq(c, expected[id][i], id .. " " .. token)
			end
		end
	end)

	it("have about the same luminance, so shape and word carry the meaning (ST-04)", function()
		for _, token in ipairs(STATES) do near(luminance(token), 0.215, 0.003, token) end
	end)

	it("never use the colours of the game's threat status to draw (ST-05)", function()
		truthy(Mock.ns.ReportsDoor.Load())   -- the files of the reports are read too (ADR 0043)
		for _, name in ipairs(Mock.loadedFiles) do
			if name:find("^AzerothThreatwarden/UI/") or name:find("^AzerothThreatwarden_Reports/UI/") then
				falsy(Mock.ReadSource(name):find("GetThreatStatusColor", 1, true), name)
				falsy(Mock.ReadSource(name):find("StatusColor", 1, true), name)
			end
		end
	end)
end)

-- CIE76 distance of two tokens: how far apart two colours look.
local function lab(token, theme)
	local r, g, b = Th().Color(token, theme)
	local function lin(c) if c <= 0.04045 then return c / 12.92 end return ((c + 0.055) / 1.055) ^ 2.4 end
	r, g, b = lin(r), lin(g), lin(b)
	local function f(t) if t > 0.008856 then return t ^ (1 / 3) end return 7.787 * t + 16 / 116 end
	local x = f((0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047)
	local y = f(0.2126 * r + 0.7152 * g + 0.0722 * b)
	local z = f((0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883)
	return 116 * y - 16, 500 * (x - y), 200 * (y - z)
end
local function distance(a, b, theme)
	local l1, a1, b1 = lab(a, theme)
	local l2, a2, b2 = lab(b, theme)
	return math.sqrt((l1 - l2) ^ 2 + (a1 - a2) ^ 2 + (b1 - b2) ^ 2)
end

describe("the colours of Vigilwarden's proximity (SPEC-11 §6.5, M21.5)", function()
	local NEAR = { "near-careful", "near-may", "near-ghost", "diff-grey", "diff-green", "diff-yellow", "diff-orange",
		"diff-red", "diff-purple" }

	it("are one set per palette, one for the dark themes and one for Aurora", function()
		deepEq(Th().NEAR_TOKENS, NEAR)
		for _, id in ipairs(Th().PALETTE_ORDER) do
			truthy(Th().SetPalette(id))
			for _, token in ipairs(NEAR) do
				deepEq({ Th().Color(token, "nebula") }, { Th().Color(token, "warden") }, id .. " " .. token)
				notNil(Th().NEAR_PALETTES[id].light[token])
				for _, theme in ipairs(THEMES) do isNil(Th().themes[theme][token], theme .. " " .. token) end
			end
		end
	end)

	it("are texts: at least 4.5:1 on bg and the two surfaces of a row, in every theme and palette", function()
		for _, id in ipairs(Th().PALETTE_ORDER) do
			Th().SetPalette(id)
			for _, theme in ipairs(THEMES) do
				for _, token in ipairs(NEAR) do
					for _, back in ipairs({ "bg", "surface-1", "surface-2" }) do
						local c = contrast(token, back, theme)
						truthy(c >= 4.5, id .. " " .. theme .. " " .. token .. " on " .. back .. ": " .. c)
					end
				end
				truthy(distance("near-careful", "near-may", theme) >= 15, id .. " " .. theme)
			end
		end
	end)
end)

-- The alignment with Accord of 2026-12-14 (ui-style 4.3 to 4.6, ADR 0032): what each new token must keep, in the three
-- themes and the three palettes, so that a value cannot go back.
describe("the contrast and the colour vision of what carries a meaning", function()
	local PALETTES = { "standard", "redgreen", "blueyellow" }
	local OUTCOMES = { "ok", "warn", "err" }
	local SIMS = { standard = {}, redgreen = { "protan", "deutan" }, blueyellow = { "tritan" } }
	local MACHADO = {
		protan = { { 0.152286, 1.052583, -0.204868 }, { 0.114503, 0.786281, 0.099216 }, { -0.003882, -0.048116, 1.051998 } },
		deutan = { { 0.367322, 0.860646, -0.227968 }, { 0.280085, 0.672501, 0.047413 }, { -0.011820, 0.042940, 0.968881 } },
		tritan = { { 1.255528, -0.076749, -0.178779 }, { -0.078411, 0.930809, 0.147602 }, { 0.004733, 0.691367, 0.303900 } },
	}
	local function lin(c) if c <= 0.04045 then return c / 12.92 end return ((c + 0.055) / 1.055) ^ 2.4 end
	local function lum(c) return 0.2126 * lin(c[1]) + 0.7152 * lin(c[2]) + 0.0722 * lin(c[3]) end
	local function ratio(a, b)
		local x, y = lum(a), lum(b)
		if x < y then x, y = y, x end
		return (x + 0.05) / (y + 0.05)
	end
	local function colour(token, theme) return { Th().Color(token, theme) } end
	local function over(top, alpha, back)
		return { top[1] * alpha + back[1] * (1 - alpha), top[2] * alpha + back[2] * (1 - alpha),
			top[3] * alpha + back[3] * (1 - alpha) }
	end
	local function labOf(c, sim)
		local v = { lin(c[1]), lin(c[2]), lin(c[3]) }
		local m = sim and MACHADO[sim]
		if m then
			local out = {}
			for i = 1, 3 do
				out[i] = math.min(1, math.max(0, m[i][1] * v[1] + m[i][2] * v[2] + m[i][3] * v[3]))
			end
			v = out
		end
		local function f(t) if t > 216 / 24389 then return t ^ (1 / 3) end return (24389 / 27 * t + 16) / 116 end
		local x = f((0.4124 * v[1] + 0.3576 * v[2] + 0.1805 * v[3]) / 0.95047)
		local y = f(0.2126 * v[1] + 0.7152 * v[2] + 0.0722 * v[3])
		local z = f((0.0193 * v[1] + 0.1192 * v[2] + 0.9505 * v[3]) / 1.08883)
		return 116 * y - 16, 500 * (x - y), 200 * (y - z)
	end
	-- CIEDE2000 (from Azeroth Accord, Tests/test_theme.lua)
	local function de(first, second, sim)
		local L1, a1, b1 = labOf(first, sim)
		local L2, a2, b2 = labOf(second, sim)
		local function chroma(a, b) return math.sqrt(a * a + b * b) end
		local cm = (chroma(a1, b1) + chroma(a2, b2)) / 2
		local G = 0.5 * (1 - math.sqrt(cm ^ 7 / (cm ^ 7 + 25 ^ 7)))
		a1, a2 = (1 + G) * a1, (1 + G) * a2
		local c1, c2 = chroma(a1, b1), chroma(a2, b2)
		local function hue(a, b) if a == 0 and b == 0 then return 0 end return math.deg(math.atan2(b, a)) % 360 end
		local h1, h2 = hue(a1, b1), hue(a2, b2)
		local dh = (c1 * c2 == 0) and 0 or h2 - h1
		if dh > 180 then dh = dh - 360 elseif dh < -180 then dh = dh + 360 end
		local dH = 2 * math.sqrt(c1 * c2) * math.sin(math.rad(dh / 2))
		local lm, cp, hm = (L1 + L2) / 2, (c1 + c2) / 2, h1 + h2
		if c1 * c2 ~= 0 then
			if math.abs(h1 - h2) <= 180 then hm = (h1 + h2) / 2
			elseif h1 + h2 < 360 then hm = (h1 + h2 + 360) / 2
			else hm = (h1 + h2 - 360) / 2 end
		end
		local t = 1 - 0.17 * math.cos(math.rad(hm - 30)) + 0.24 * math.cos(math.rad(2 * hm))
			+ 0.32 * math.cos(math.rad(3 * hm + 6)) - 0.20 * math.cos(math.rad(4 * hm - 63))
		local sl = 1 + 0.015 * (lm - 50) ^ 2 / math.sqrt(20 + (lm - 50) ^ 2)
		local sc, sh = 1 + 0.045 * cp, 1 + 0.015 * cp * t
		local rt = -2 * math.sqrt(cp ^ 7 / (cp ^ 7 + 25 ^ 7)) * math.sin(math.rad(60 * math.exp(-((hm - 275) / 25) ^ 2)))
		local l, c, h = (L2 - L1) / sl, (c2 - c1) / sc, dH / sh
		return math.sqrt(l * l + c * c + h * h + rt * c * h)
	end
	-- the smallest distance of two colours, with normal vision and with each one the palette is for
	local function apart(a, b, palette)
		local low = de(a, b)
		for _, sim in ipairs(SIMS[palette]) do low = math.min(low, de(a, b, sim)) end
		return low
	end
	-- fn(palette, theme) for the nine looks
	local function each(fn)
		for _, palette in ipairs(PALETTES) do
			truthy(Th().SetPalette(palette))
			for _, theme in ipairs(THEMES) do fn(palette, theme, palette .. " " .. theme) end
		end
		Th().SetPalette("standard")
	end

	it("measures with CIEDE2000: white to black is 100", function()
		near(de({ 1, 1, 1 }, { 0, 0, 0 }), 100, 0.05)
		near(de({ 0.2, 0.4, 0.6 }, { 0.2, 0.4, 0.6 }), 0, 1e-9)
	end)

	it("ok, warn, err read as text on every surface, and as a badge", function()
		each(function(_, theme, where)
			for _, token in ipairs(OUTCOMES) do
				local c = worst({ token }, SURFACES, theme)
				truthy(c >= 4.5, where .. " " .. token .. " " .. c)
				-- the badge of the kit lies on surface-1 (Widgets.Badge), the pill of the window on the title bar
				local ink = colour(token, theme)
				c = ratio(ink, over(ink, 0.16, colour("surface-1", theme)))
				truthy(c >= 4.5, where .. " badge " .. token .. " " .. c)
			end
			-- the pills of the reports: a row under the pointer is surface-2
			for _, token in ipairs({ "warn", "text-2", "accent-text" }) do
				local ink = colour(token, theme)
				local c = ratio(ink, over(ink, 0.16, colour("surface-2", theme)))
				truthy(c >= 4.5, where .. " pill " .. token .. " " .. c)
			end
			local muted = colour("text-3", theme)
			truthy(ratio(muted, over(muted, 0.16, colour("surface-1", theme))) >= 4.5, where .. " pill text-3")
			truthy(contrast("on-error", "err", theme) >= 4.5, where .. " on-error")
		end)
	end)

	it("the pool alert's window reads in every look: its words, the empty segment's edge, the handle (SPEC-12 §2.4)",
		function()
		each(function(_, theme, where)
			for _, ink in ipairs({ "warn", "text-1", "text-2" }) do
				truthy(contrast(ink, "bg", theme) >= 4.5, where .. " " .. ink .. " on bg")
			end
			truthy(contrast("text-3", "bg", theme) >= 4.5, where .. " the calm border and segments")
			truthy(contrast("outline", "bg", theme) >= 3, where .. " the edge of an empty segment")
			truthy(contrast("on-accent", "accent", theme) >= 4.5, where .. " the handle")
		end)
	end)

	it("the edge of a control reaches 3:1 on the surfaces where one lies, which raised is not", function()
		for _, theme in ipairs(THEMES) do
			local c = worst({ "outline" }, { "bg", "surface-1", "surface-2", "surface-3" }, theme)
			truthy(c >= 3, theme .. " " .. c)
			-- the pointer on a button of the replay makes its edge stronger, not weaker
			truthy(worst({ "text-3" }, { "bg" }, theme) > worst({ "outline" }, { "bg" }, theme), theme)
		end
	end)

	it("the chosen row reads, and what does not read on it is written in its own ink", function()
		eq(Th().OnSelection("text-1", true), "text-1")
		eq(Th().OnSelection("text-3", false), "text-3")
		each(function(_, theme, where)
			for _, token in ipairs({ "text-1", "text-2", "text-3", "accent-text", "ok", "warn", "err" }) do
				local c = contrast(Th().OnSelection(token, true), "secondary-container", theme)
				truthy(c >= 4.5, where .. " " .. token .. " " .. c)
			end
			for _, tone in ipairs({ "warn", "text-2", "text-3", "accent-text" }) do
				local c = ratio(colour("on-secondary-container", theme),
					over(colour(tone, theme), 0.16, colour("secondary-container", theme)))
				truthy(c >= 4.5, where .. " pill " .. tone .. " " .. c)
			end
			truthy(contrast("accent", "secondary-container", theme) >= 3, where .. " the bar of the chosen row")
			for _, token in ipairs({ "text-1", "text-2" }) do
				local c = contrast(token, "surface-3", theme)
				truthy(c >= 4.5, where .. " tooltip " .. token .. " " .. c)
			end
			for _, kind in ipairs(OUTCOMES) do   -- the icon of a line's kind, beside a text in text-1
				local c = contrast(kind, "surface-3", theme)
				truthy(c >= 3, where .. " tooltip icon " .. kind .. " " .. c)
			end
		end)
	end)

	it("ok, warn and err stay 10 apart, the threat states 7, in the vision each palette is for", function()
		each(function(palette, theme, where)
			for i, a in ipairs(OUTCOMES) do
				for j = i + 1, 3 do
					local d = apart(colour(a, theme), colour(OUTCOMES[j], theme), palette)
					truthy(d >= 10, where .. " " .. a .. " " .. OUTCOMES[j] .. " " .. d)
				end
			end
			local seen = { "state-safe", "state-warning", "state-danger", "state-ward" }
			for i = 1, #seen do
				for j = i + 1, #seen do
					truthy(apart(colour(seen[i]), colour(seen[j]), palette) >= 7, where .. " " .. seen[i] .. " " .. seen[j])
				end
			end
		end)
	end)

	it("the estimates and the difficulties stay 7 apart, and an estimate never looks like DANGER", function()
		local near_, diff = {}, {}
		for _, token in ipairs(Th().NEAR_TOKENS) do
			local list = token:find("^near") and near_ or diff
			list[#list + 1] = token
		end
		each(function(palette, theme, where)
			for _, list in ipairs({ near_, diff }) do
				for i, a in ipairs(list) do
					for j = i + 1, #list do
						local d = apart(colour(a, theme), colour(list[j], theme), palette)
						truthy(d >= 7, where .. " " .. a .. " " .. list[j] .. " " .. d)
					end
				end
			end
			for _, token in ipairs(near_) do
				local d = apart(colour(token, theme), colour("state-danger"), palette)
				truthy(d >= 10, where .. " " .. token .. " DANGER " .. d)
			end
		end)
		local text = readFile("docs/specs/SPEC-11-vigilwarden.md")
		for _, token in ipairs(Th().NEAR_TOKENS) do
			Th().SetPalette("redgreen")
			local pair = "`" .. hexOf(token, "nebula") .. "` / `" .. hexOf(token, "aurora") .. "`"
			local row = text:match("\n| `" .. token:gsub("%-", "%%-") .. "` |([^\n]*)")
			notNil(row, token)
			truthy(row:find(pair, 1, true), token .. " redgreen " .. pair)
		end
	end)

	it("the outcomes have the values of ui-style 4.4, and go back with the palette", function()
		local text = spec()
		for _, palette in ipairs({ "redgreen", "blueyellow" }) do
			Th().SetPalette(palette)
			local cells = {}
			for _, theme in ipairs(THEMES) do
				cells[#cells + 1] = ("`%s` / `%s` / `%s`"):format(hexOf("ok", theme), hexOf("warn", theme), hexOf("err", theme))
			end
			contains(text, "| `" .. palette .. "` | " .. table.concat(cells, " | ") .. " |")
		end
		Th().SetPalette("standard")
		eq(hexOf("ok", "aurora"), "#176A46"); eq(hexOf("warn", "aurora"), "#835300"); eq(hexOf("err", "aurora"), "#B02329")
		eq(hexOf("ok", "nebula"), "#46C28F"); eq(hexOf("err", "warden"), "#FC7C6B")
	end)

	-- Aurora's teal is near that theme's `ok`: the owner chose it on the mockups of 2026-12-14 (ADR 0032). The player asks
	-- for this colour, and a control says its state with a place or a shape too. The value it must keep, per palette.
	local AURORA_OK_EXCEPTION = { standard = 9, blueyellow = 2.5 }

	it("the teal of what is on looks like neither SAFE nor ok, but for the named exception of Aurora", function()
		each(function(palette, theme, where)
			local teal = colour("control-active", theme)
			truthy(apart(teal, colour("state-safe"), palette) >= 10, where .. " SAFE")
			local d = apart(teal, colour("ok", theme), palette)
			local floor = theme == "aurora" and AURORA_OK_EXCEPTION[palette] or 10
			truthy(d >= floor, where .. " ok " .. d)
		end)
		for _, theme in ipairs(THEMES) do
			truthy(worst({ "control-active" }, SURFACES, theme) >= 3, theme)
			truthy(contrast("surface-1", "control-active", theme) >= 4.5, theme)
		end
	end)

	it("the teal is no class colour, where the names have theirs (15)", function()
		local CLASSES = { "C69B6D", "F48CBA", "AAD372", "FFF468", "FFFFFF", "0070DD", "3FC7EB", "8788EE", "FF7C0A" }
		for _, theme in ipairs({ "nebula", "warden" }) do
			for _, hex in ipairs(CLASSES) do
				local c = { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 }
				truthy(de(colour("control-active", theme), c) >= 15, theme .. " " .. hex)
			end
		end
	end)

	it("a class colour is darkened on the light theme until its mark shows, and left alone on the dark ones", function()
		for _, c in ipairs({ { 1, 1, 1 }, { 1, 0.96, 0.41 }, { 0.67, 0.83, 0.45 }, { 0.25, 0.78, 0.92 } }) do
			deepEq({ Th().Readable(c[1], c[2], c[3], "nebula") }, c)
			local mark = { Th().Readable(c[1], c[2], c[3], "aurora", Th().MARK_CONTRAST) }
			local text = { Th().Readable(c[1], c[2], c[3], "aurora") }
			for _, surface in ipairs(SURFACES) do
				truthy(ratio(mark, colour(surface, "aurora")) >= 3, surface)
				truthy(ratio(text, colour(surface, "aurora")) >= 4.5, surface)
			end
		end
	end)
end)

describe("the colour of what is on (ui-style 4.6, ADR 0032)", function()
	it("is the theme's by default and the teal when chosen; nothing else changes", function()
		eq(Th().ActiveColour(), "theme")
		for _, theme in ipairs(THEMES) do
			eq(hexOf("active", theme), hexOf("accent", theme)); eq(hexOf("active-end", theme), hexOf("accent-2", theme))
			eq(hexOf("segment", theme), hexOf("raised", theme)); eq(hexOf("on-segment", theme), hexOf("text-1", theme))
		end
		local accent = hexOf("accent")
		truthy(C():Set("account.settings.activeColour", "teal"))
		for _, theme in ipairs(THEMES) do
			for _, role in ipairs({ "active", "active-end", "segment" }) do
				eq(hexOf(role, theme), hexOf("control-active", theme), role)
			end
			for _, role in ipairs({ "on-active", "on-segment" }) do eq(hexOf(role, theme), hexOf("surface-1", theme), role) end
		end
		eq(hexOf("accent"), accent)
		C():ResetSettings()
		eq(hexOf("active"), accent)
	end)

	it("survives a reload, repaints once and refuses another name", function()
		truthy(C():Set("account.settings.activeColour", "teal"))
		Mock.Reload()
		eq(Th().ActiveColour(), "teal")
		eq(hexOf("active"), "#36B7AE")
		local heard = 0
		Mock.ns.Bus.On("THEME_CHANGED", function() heard = heard + 1 end)
		truthy(C():Set("account.settings.activeColour", "theme"))
		eq(heard, 1)
		falsy(Th().SetActiveColour("orange"))
		eq(Th().ActiveColour(), "theme")
		truthy(Th().SetActiveColour("teal"))
	end)

	it("no file of the interface asks for control-active or accent where it means what is on", function()
		truthy(Mock.ns.ReportsDoor.Load())
		for _, name in ipairs(Mock.loadedFiles) do
			if name:find("^AzerothThreatwarden") and not name:find("UI/Theme%.lua$") then
				falsy(Mock.ReadSource(name):find('"control-active"', 1, true), name .. ": ask for the role `active`")
			end
		end
		falsy(Mock.ReadSource("AzerothThreatwarden/UI/Widgets/Controls.lua"):find('"accent"', 1, true))
	end)
end)

describe("the series tokens of the timeline (ui-style 3.5, SR-01..SR-03)", function()
	local SERIES = { "series-1", "series-2", "series-3", "series-4", "series-5", "series-6" }

	it("are six, defined by every theme", function()
		deepEq(Th().SERIES, SERIES)
		for _, id in ipairs(THEMES) do
			for _, token in ipairs(SERIES) do notNil(Th().themes[id][token], id .. " " .. token) end
		end
	end)

	it("have the values the specification writes", function()
		local section = spec():match("### 3%.5.-\n## 4%.")
		notNil(section)
		local found = 0
		for token, nebula, aurora, warden in
			section:gmatch("\n| `(series%-%d)` | `(#%x+)`[^|]*| `(#%x+)`[^|]*| `(#%x+)`") do
			eq(hexOf(token, "nebula"), nebula, token)
			eq(hexOf(token, "aurora"), aurora, token)
			eq(hexOf(token, "warden"), warden, token)
			found = found + 1
		end
		eq(found, 6)
	end)

	it("reach 3:1 on bg and surface-1 in every theme (SR-01), with the numbers of the specification", function()
		local section = spec():match("### 3%.5.-\n## 4%.")
		for _, id in ipairs(THEMES) do
			for _, token in ipairs(SERIES) do
				truthy(worst({ token }, { "bg", "surface-1" }, id) >= 3, id .. " " .. token)
			end
		end
		local found = 0
		for token, nebula, aurora, warden in
			section:gmatch("\n| `(series%-%d)` | `#%x+` %((%d+,%d+)%) | `#%x+` %((%d+,%d+)%) | `#%x+` %((%d+,%d+)%)") do
			for id, text in pairs({ nebula = nebula, aurora = aurora, warden = warden }) do
				eq(worst({ token }, { "bg", "surface-1" }, id), tonumber((text:gsub(",", "."))), id .. " " .. token)
			end
			found = found + 1
		end
		eq(found, 6)
	end)

	it("look apart from the four state hues and from each other (SR-02)", function()
		for _, id in ipairs(THEMES) do
			for i, token in ipairs(SERIES) do
				for _, state in ipairs(STATES) do
					truthy(distance(token, state, id) >= 30, id .. " " .. token .. " " .. state)
				end
				for j = i + 1, #SERIES do
					truthy(distance(token, SERIES[j], id) >= 30, id .. " " .. token .. " " .. SERIES[j])
				end
			end
		end
	end)
end)

describe("a pooled region painted again (Theme.Paint)", function()
	it("keeps one colour only, which follows the theme", function()
		local f = CreateFrame("Frame")
		local t = f:CreateTexture()
		Th().Paint(t, "tint", "state-danger")
		Th().Paint(t, "fill", "series-2", 0.5)
		deepEq(t._vertex, { 1, 1, 1, 1 }, "the old tint is taken off")
		truthy(Th().Apply("aurora"))
		local r, g, b = Th().Color("series-2", "aurora")
		near(t._texture[1], r, 1e-6); near(t._texture[2], g, 1e-6); near(t._texture[3], b, 1e-6)
		near(t._texture[4], 0.5, 1e-6)
		Th().Paint(t, "tint", "series-3")
		t._texture = "an image"
		truthy(Th().Apply("warden"))
		eq(t._texture, "an image", "the old fill does not come back")
		near3(t, "series-3", "warden")
	end)

	it("is told by /atw debug whether the client has Line regions", function()
		truthy(Th().Probes().lines)
		contains(table.concat(Th().DebugLines(), "\n"), "line regions yes")
	end)
end)

describe("changing theme without /reload", function()
	it("recolours every registered region at once", function()
		local f = CreateFrame("Frame")
		local tinted, solid, text = f:CreateTexture(), f:CreateTexture(), f:CreateFontString()
		Th().Tint(tinted, "accent"); Th().Fill(solid, "bg"); Th().Text(text, "text-1")
		local state = f:CreateTexture()
		Th().Tint(state, "state-danger")
		for _, id in ipairs({ "aurora", "warden", "nebula" }) do
			truthy(Th().Apply(id))
			near3(tinted, "accent", id)
			near(solid._texture[1], (Th().Color("bg", id)), 1e-6, id)
			near((text:GetTextColor()), (Th().Color("text-1", id)), 1e-6, id)
			near3(state, "state-danger", "nebula")
		end
	end)

	it("an unknown theme changes nothing", function()
		falsy(Th().Apply("nope"))
		eq(Th().Current(), "nebula")
	end)

	it("registering a region again replaces its token, and a class colour survives the change", function()
		local tex = CreateFrame("Frame"):CreateTexture()
		Th().Tint(tex, "ok"); Th().Tint(tex, "err")
		near3(tex, "err")
		local fs = CreateFrame("Frame"):CreateFontString()
		Th().Text(fs, "text-2"); Th().ClassText(fs, 0.2, 0.4, 0.6)
		Th().Apply("warden")
		near((fs:GetTextColor()), 0.2, 1e-6)
		Th().Apply("aurora")
		near((fs:GetTextColor()), (Th().Color("text-1")), 1e-6, "only the square is coloured on a light theme")
	end)

	it("recolouring a registered region allocates nothing, and Apply paints the last colour (ARC-06)", function()
		local paint = function() end
		local region = { SetVertexColor = paint, SetColorTexture = paint, SetTextColor = paint }
		local text = CreateFrame("Frame"):CreateFontString()
		Th().Tint(region, "ok")
		Th().Text(text, "text-2")
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			local before = collectgarbage("count")
			for i = 1, 1000 do
				Th().Tint(region, i % 2 == 0 and "ok" or "err")
				Th().Fill(region, "accent")
			end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		truthy(grown < 4, "grew by " .. grown .. " KB")
		-- a class colour written over a token, and a token over the class colour, leave one colour each
		Th().ClassText(text, 0.2, 0.4, 0.6)
		Th().Text(text, "text-3")
		Th().Apply("aurora")
		near((text:GetTextColor()), (Th().Color("text-3", "aurora")), 1e-6)
		Th().TextRGB(text, 0.7, 0.1, 0.1)
		Th().Apply("warden")
		near((text:GetTextColor()), 0.7, 1e-6)
	end)

	it("Call runs now and on every Apply, and THEME_CHANGED goes on the Bus", function()
		local seen, heard = {}, {}
		Mock.ns.Bus.On("THEME_CHANGED", function(id) heard[#heard + 1] = id end)
		Th().Call({}, function(_, id) seen[#seen + 1] = id end)
		Th().Apply("warden")
		deepEq(seen, { "nebula", "warden" }); deepEq(heard, { "warden" })
	end)

	it("a region that fails to repaint does not stop the others", function()
		local armed = false
		local broken = { SetVertexColor = function() if armed then error("boom") end end }
		Th().Tint(broken, "ok")
		local good = CreateFrame("Frame"):CreateTexture()
		Th().Tint(good, "accent")
		armed = true
		truthy(Th().Apply("aurora"))
		near3(good, "accent", "aurora")
		eq(Th().applyFailures, 1)
		contains(table.concat(Th().DebugLines(), "\n"), "repaint failures: 1 (last:")
	end)

	it("the registry holds its regions weakly", function()
		collectgarbage(); collectgarbage()
		local n0 = Th().Count()
		do Th().Tint({ SetVertexColor = function() end }, "ok"); eq(Th().Count(), n0 + 1) end
		collectgarbage(); collectgarbage()
		eq(Th().Count(), n0)
	end)
end)

describe("the saved look", function()
	it("is per account, with its defaults, applied at load", function()
		local s = AzerothThreatwardenDB.settings
		eq(s.theme, "nebula"); eq(s.effects, true); eq(s.animations, true); eq(s.font, "addon")
		eq(Th().Current(), "nebula")
		truthy(Th().EffectsOn()); truthy(Th().AnimationsOn())
		isNil(AzerothThreatwardenCharDB.theme)
	end)

	it("Theme.Set saves, applies and survives /reload", function()
		truthy(Th().Set("warden"))
		eq(C():Get("account.settings.theme"), "warden")
		Mock.Reload()
		eq(Th().Current(), "warden")
	end)

	it("repaints once for a batch of changes (Reset settings, M8.6)", function()
		truthy(C():Set("account.settings.theme", "aurora"))
		truthy(C():Set("account.settings.palette", "redgreen"))
		truthy(C():Set("account.settings.effects", false))
		local heard = 0
		Mock.ns.Bus.On("THEME_CHANGED", function() heard = heard + 1 end)
		C():ResetSettings()
		eq(heard, 1)
		eq(Th().Current(), "nebula")
		eq(Th().Palette(), "standard")
		falsy(C().more)
	end)

	it("a theme chosen through Config is applied at once", function()
		truthy(C():Set("account.settings.theme", "aurora"))
		eq(Th().Current(), "aurora")
		C():ResetSettings()
		eq(Th().Current(), "nebula")
	end)

	it("an unknown theme is refused and a damaged saved one falls back to Nebula", function()
		local ok, why = Th().Set("nope")
		falsy(ok); eq(why, "bad value")
		AzerothThreatwardenDB.settings.theme = "mauve"
		Mock.Reload()
		eq(Th().Current(), "nebula")
	end)

	it("data of a newer schema is not rewritten: the theme is not saved", function()
		T.boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 10, settings = { theme = "warden" } } } end)
		eq(Th().Current(), "warden", "the read-only data is read")
		local ok, why = Th().Set("aurora")
		falsy(ok); eq(why, "read-only")
		eq(AzerothThreatwardenDB.settings.theme, "warden")
		eq(Th().Current(), "warden")
	end)

	it("/atw debug has a Look section with the look and the client's answers", function()
		local text = table.concat(Th().DebugLines(), "\n")
		contains(text, "theme nebula, effects on, animations on, font source addon")
		contains(text, "font objects: 29, using the game's font: 0")
		contains(text, "client: 9-slice yes")
		contains(text, "textures the client refused: 0")
		contains(Mock.ns.Diagnostics.Report(), "== Look ==")
	end)
end)

describe("fonts", function()
	it("every object is named AzerothThreatwardenFont<Id>, uses a file of the addon and has the compact ids", function()
		eq(Th().SetupFonts("addon"), 0)
		for id, size in pairs({ DisplaySmall = 12, Tab = 14, TabCompact = 11, Row = 11, RowMono = 11, Badge = 9,
			Display = 22, Body = 13 }) do
			eq(Th().fontSpecs[id][2], size, id)
		end
		for id, s in pairs(Th().fontSpecs) do
			eq(Th().FontName(id), "AzerothThreatwardenFont" .. id)
			notNil(_G["AzerothThreatwardenFont" .. id], id)
			contains(Th().Font(id):GetFont(), "Media\\Fonts\\")
			truthy(s[2] >= 9, id)
		end
	end)

	it("gives the one outlined font (SmallOutline, the group labels over a bar) its flag everywhere, and no other", function()
		eq(Th().SetupFonts("addon"), 0)
		deepEq(Th().fontSpecs.SmallOutline, { "text", 11, "OUTLINE" })
		for id in pairs(Th().fontSpecs) do
			eq(select(3, Th().Font(id):GetFont()), id == "SmallOutline" and "OUTLINE" or "", id)
		end
		-- the same through the game's fonts, the name fonts of another script and a language of its own script
		eq(Th().SetupFonts("game"), 29)
		eq(select(3, Th().Font("SmallOutline"):GetFont()), "OUTLINE")
		eq(select(3, Th().Font("Small"):GetFont()), "")
		Th().SetupFonts("addon")
		eq(select(3, Th().NameFont("SmallOutline", "hangul"):GetFont()), "OUTLINE")
		eq(select(3, Th().NameFont("Small", "hangul"):GetFont()), "")
		eq(select(3, Th().LanguageFont("koKR", "SmallOutline"):GetFont()), "OUTLINE")
		Th().SetupFonts("game")
		eq(select(3, Th().NameFont("SmallOutline", "hangul"):GetFont()), "OUTLINE")
		Th().SetupFonts("addon")
	end)

	it("falls back to the game font when a file does not load", function()
		Mock.missingFonts[A().Assets.fonts.display.path] = true
		eq(Th().SetupFonts("addon"), 2, "Display and DisplaySmall")
		eq(Th().fontStatus.Display, "game"); eq(Th().fontStatus.Body, "addon")
		falsy(Th().Font("Display"):GetFont():find("Media", 1, true))
	end)

	it("the saved setting chooses the game's fonts", function()
		truthy(C():Set("account.settings.font", "game"))
		for id in pairs(Th().fontSpecs) do eq(Th().fontStatus[id], "game", id) end
		truthy(C():Set("account.settings.font", "addon"))
		eq(Th().fontStatus.Body, "addon")
	end)

	it("a text of the theme takes its font object and its token", function()
		local fs = Th().NewText(CreateFrame("Frame"), "H1", "accent-text")
		eq(fs:GetFontObject(), Th().Font("H1"))
		Th().Apply("warden")
		near((fs:GetTextColor()), 0xD9 / 255, 1e-6)
	end)
end)

describe("pixels, shapes and glows", function()
	it("Px gives one physical pixel in UI units, and works without a screen size", function()
		Mock.screen.height = 1080
		UIParent:SetScale(0.5)
		near(Th().Px(1), (768 / 1080) / 0.5, 1e-9)
		GetPhysicalScreenSize = nil
		UIParent:SetScale(1)
		near(Th().Px(2), 2, 1e-9)
	end)

	it("every sliced texture gets the margin of the table, no pixel snapping and its token", function()
		local f = CreateFrame("Frame")
		for key, a in pairs(A().Assets.textures) do
			if a.slice then
				local tex = Th().Slice(f, key, "surface-1")
				deepEq({ tex:GetTextureSliceMargins() }, { a.slice, a.slice, a.slice, a.slice }, key)
				falsy(tex:IsSnappingToPixelGrid(), key)
				near3(tex, "surface-1")
			end
		end
	end)

	it("effects off hide glows and shadows; the light theme draws glows without additive light", function()
		local f = CreateFrame("Frame")
		local glow = Th().Glow(f, "glow_s", "neon")
		local panel = Th().Panel(f, { shadow = true, highlight = true, radius = 8 })
		truthy(glow:IsShown()); truthy(panel.shadow:IsShown()); truthy(glow._additive)
		C():Set("account.settings.effects", false)
		falsy(glow:IsShown()); falsy(panel.shadow:IsShown())
		C():Set("account.settings.effects", true)
		truthy(glow:IsShown())
		Th().Apply("aurora")
		falsy(glow._additive)
		Th().GlowShow(glow, false)
		falsy(glow:IsShown())
	end)
end)

describe("motion", function()
	it("uses the three durations of the ecosystem", function()
		eq(Mo().FAST, 0.12); eq(Mo().BASE, 0.2); eq(Mo().SLOW, 0.32)
	end)

	it("a fade plays on the OUT curve and ends at its alpha", function()
		local f, done = CreateFrame("Frame"), false
		truthy(Mo().Fade(f, 0.5, nil, function() done = true end))
		Mock.FinishAnimations()
		eq(f:GetAlpha(), 0.5); truthy(done)
	end)

	it("with Animations off everything ends at once", function()
		C():Set("account.settings.animations", false)
		falsy(Mo().On())
		local f, done = CreateFrame("Frame"), false
		falsy(Mo().Fade(f, 0.25, nil, function() done = true end))
		eq(f:GetAlpha(), 0.25); truthy(done)
		local seen = {}
		falsy(Mo().Tween(f, 0.12, function(_, v) seen[#seen + 1] = v end))
		deepEq(seen, { 1 })
		isNil(f:GetScript("OnUpdate"))
	end)

	it("a tween runs from 0 to 1 on the frame's updates and then lets them go", function()
		local f, seen = CreateFrame("Frame"), {}
		truthy(Mo().Tween(f, 0.12, function(_, v) seen[#seen + 1] = v end))
		Mock.RunScript(f, "OnUpdate", 0.06)
		Mock.RunScript(f, "OnUpdate", 0.07)
		eq(seen[1], 0); near(seen[2], 0.75, 1e-9, "OUT: three quarters of the way at half the time"); eq(seen[3], 1)
		isNil(f:GetScript("OnUpdate"))
	end)

	it("a frame hidden in the middle of a tween is put in its end state", function()
		local f, last = CreateFrame("Frame"), nil
		Mo().Tween(f, 0.12, function(_, v) last = v end)
		f:Hide()
		eq(last, 1); isNil(f:GetScript("OnUpdate"))
		last = nil
		Mo().Tween(f, 0.12, function(_, v) last = v end)
		eq(last, 1, "a hidden frame does not animate")
	end)
end)

describe("the heat of the monitor rows (SPEC-07 §3.2, ui-style §3.8, M8.3)", function()
	local function lin(c) if c <= 0.04045 then return c / 12.92 end return ((c + 0.055) / 1.055) ^ 2.4 end
	local function lum(r, g, b) return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b) end
	local function ratio(a, b)
		if a < b then a, b = b, a end
		return (a + 0.05) / (b + 0.05)
	end
	-- the state token at `alpha` over `surface`, as the client blends a texture with that alpha
	local function heated(state, surface, alpha, theme)
		local sr, sg, sb = Th().Color(state, theme)
		local br, bg, bb = Th().Color(surface, theme)
		return lum(sr * alpha + br * (1 - alpha), sg * alpha + bg * (1 - alpha), sb * alpha + bb * (1 - alpha))
	end
	local function round(v) return math.floor(v * 100 + 0.5) / 100 end
	-- the worst contrast of an ink on every state's heat at step 4, on surface-1 and on surface-2 (the hover)
	local function worstOnHeat(ink, theme)
		local alpha = Mock.ns.Heatmap.ALPHA[4]
		local low
		for _, state in ipairs({ "state-safe", "state-warning", "state-danger", "state-ward" }) do
			for _, surface in ipairs({ "surface-1", "surface-2" }) do
				local c = ratio(luminance(ink, theme), heated(state, surface, alpha, theme))
				low = low and math.min(low, c) or c
			end
		end
		return round(low)
	end

	-- written in ui-style §3.8
	local EXPECTED = {
		nebula = { ["text-1"] = 13.20, ["text-2"] = 7.97, ["text-3"] = 4.95, ["accent-text"] = 6.45 },
		aurora = { ["text-1"] = 12.09, ["text-2"] = 5.95, ["text-3"] = 4.24, ["accent-text"] = 4.95 },
		warden = { ["text-1"] = 10.19, ["text-2"] = 7.26, ["text-3"] = 4.83, ["accent-text"] = 6.42 },
	}
	local RULE = { ["text-1"] = 4.5, ["text-2"] = 4.5, ["text-3"] = 3, ["accent-text"] = 4.5 }

	it("step 4 is the strongest, and every step is a fraction of the state colour", function()
		local A = Mock.ns.Heatmap.ALPHA
		for step = 1, 4 do truthy(A[step] > A[step - 1], step) end
		eq(A[0], 0)
		eq(A[4], 0.18)
	end)

	it("keeps the text readable on the strongest heat in every theme, with the numbers of the specification", function()
		for _, id in ipairs(THEMES) do
			for ink, rule in pairs(RULE) do
				local c = worstOnHeat(ink, id)
				truthy(c >= rule, id .. " " .. ink .. " " .. c)
				eq(c, EXPECTED[id][ink], id .. " " .. ink)
			end
		end
		local text = spec()
		contains(text, "| Nebula | 13,20 | 7,97 | 4,95 | 6,45 |")
		contains(text, "| Aurora | 12,09 | 5,95 | 4,24 | 4,95 |")
		contains(text, "| Warden | 10,19 | 7,26 | 4,83 | 6,42 |")
	end)

	it("the bar of a row draws its fill on its own opaque track, above the heat: ST-03 holds there unchanged", function()
		boot(function(M) M.features = { monitor = true, heatmap = true } end)
		local bar = Mock.ns.Widgets.ThreatBar(UIParent, {})
		local trackFill = bar.track.fill
		eq(trackFill._layer, "BACKGROUND")
		local r, g, b, a = trackFill:GetVertexColor()
		local er, eg, eb = Th().Color("surface-3")
		near(r, er, 1e-6) near(g, eg, 1e-6) near(b, eb, 1e-6)
		eq(a, 1, "opaque: the heat does not show through")
		for _, id in ipairs(THEMES) do
			for _, token in ipairs({ "state-safe", "state-warning", "state-danger" }) do
				truthy(contrast(token, "surface-3", id) >= 3, id .. " " .. token)
			end
		end
	end)
end)

describe("the colour-blind palettes (SPEC-07 §5.2, ui-style §4.4, M8.4)", function()
	before_boot(function(M) M.features = { monitor = true, accessibility = true } end)

	local PALETTES = { "standard", "redgreen", "blueyellow" }
	-- each palette and the simulated vision it is made for (AC-04); `standard` is measured with no minimum
	local FOR = { redgreen = { "protan", "deutan" }, blueyellow = { "tritan" } }
	local VISIONS = { "normal", "protan", "deutan", "tritan" }
	local VISION_WORD = { normal = "normale", protan = "protanopia", deutan = "deuteranopia", tritan = "tritanopia" }
	-- Machado, Oliveira and Fernandes 2009, severity 1.0, applied to linear RGB
	local MACHADO = {
		protan = { { 0.152286, 1.052583, -0.204868 }, { 0.114503, 0.786281, 0.099216 }, { -0.003882, -0.048116, 1.051998 } },
		deutan = { { 0.367322, 0.860646, -0.227968 }, { 0.280085, 0.672501, 0.047413 }, { -0.011820, 0.042940, 0.968881 } },
		tritan = { { 1.255528, -0.076749, -0.178779 }, { -0.078411, 0.930809, 0.147602 }, { 0.004733, 0.691367, 0.303900 } },
	}
	local PAIRS = { { "state-safe", "state-warning" }, { "state-safe", "state-danger" },
		{ "state-warning", "state-danger" }, { "state-ward", "state-warning" }, { "state-ward", "state-danger" } }

	local function lin(c) if c <= 0.04045 then return c / 12.92 end return ((c + 0.055) / 1.055) ^ 2.4 end
	local function seen(token, vision)
		local r, g, b = Th().Color(token)
		local v = { lin(r), lin(g), lin(b) }
		local m = MACHADO[vision]
		if m then
			local out = {}
			for i = 1, 3 do
				out[i] = math.min(1, math.max(0, m[i][1] * v[1] + m[i][2] * v[2] + m[i][3] * v[3]))
			end
			v = out
		end
		local function f(t) if t > 0.008856 then return t ^ (1 / 3) end return 7.787 * t + 16 / 116 end
		local x = f((0.4124 * v[1] + 0.3576 * v[2] + 0.1805 * v[3]) / 0.95047)
		local y = f(0.2126 * v[1] + 0.7152 * v[2] + 0.0722 * v[3])
		local z = f((0.0193 * v[1] + 0.1192 * v[2] + 0.9505 * v[3]) / 1.08883)
		return 116 * y - 16, 500 * (x - y), 200 * (y - z)
	end
	local function apart(a, b, vision)
		local l1, a1, b1 = seen(a, vision)
		local l2, a2, b2 = seen(b, vision)
		return math.sqrt((l1 - l2) ^ 2 + (a1 - a2) ^ 2 + (b1 - b2) ^ 2)
	end
	local function it_(v, d) return (string.format("%." .. (d or 2) .. "f", v):gsub("%.", ",")) end

	it("are the three of Config, in order, with the same tokens; standard is today's", function()
		deepEq(Th().PALETTE_ORDER, PALETTES)
		deepEq(Mock.ns.Config.PALETTES, PALETTES)
		for _, id in ipairs(PALETTES) do
			local p = Th().STATE_PALETTES[id]
			for _, token in ipairs(STATES) do notNil(p[token], id .. " " .. token) end
			deepEq(p["on-state"], Th().STATE_PALETTES.standard["on-state"], id)
			local n = 0
			for _ in pairs(p) do n = n + 1 end
			eq(n, 6, id .. " changes only the state tokens (AC-02)")
			for _, theme in ipairs(THEMES) do
				for token in pairs(p) do isNil(Th().themes[theme][token], theme .. " " .. token) end
			end
		end
		eq(Th().Palette(), "standard")
		eq(hexOf("state-safe"), "#299159")
	end)

	it("keep ST-02 and ST-03 in every theme and one luminance band, with the table of the specification", function()
		local text = spec()
		for _, id in ipairs(PALETTES) do
			truthy(Th().SetPalette(id))
			for _, token in ipairs(STATES) do
				local ink = worst({ "on-state" }, { token })
				truthy(ink >= 4.5, id .. " " .. token .. " on-state " .. ink)
				local row = { it_(ink) }
				for _, theme in ipairs(THEMES) do
					local c = worst({ token }, SURFACES, theme)
					truthy(c >= 3, id .. " " .. theme .. " " .. token .. " " .. c)
					row[#row + 1] = it_(c)
				end
				local lum = luminance(token)
				truthy(lum >= 0.20 and lum <= 0.27, id .. " " .. token .. " " .. lum)
				contains(text, string.format("| `%s` | `%s` `%s` | %s |", id, token, hexOf(token), table.concat(row, " | ")))
			end
		end
	end)

	it("keep the heat rule in every theme, with the numbers of the specification", function()
		local alpha = Mock.ns.Heatmap.ALPHA[4]
		local rule = { ["text-1"] = 4.5, ["text-2"] = 4.5, ["text-3"] = 3, ["accent-text"] = 4.5 }
		local inks = { "text-1", "text-2", "text-3", "accent-text" }
		local names = { nebula = "Nebula", aurora = "Aurora", warden = "Warden" }
		local text = spec()
		for _, id in ipairs(PALETTES) do
			truthy(Th().SetPalette(id))
			for _, theme in ipairs(THEMES) do
				local row = {}
				for _, ink in ipairs(inks) do
					local low = math.huge
					for _, state in ipairs({ "state-safe", "state-warning", "state-danger", "state-ward" }) do
						for _, surface in ipairs({ "surface-1", "surface-2" }) do
							local sr, sg, sb = Th().Color(state, theme)
							local br, bg, bb = Th().Color(surface, theme)
							local heated = 0.2126 * lin(sr * alpha + br * (1 - alpha))
								+ 0.7152 * lin(sg * alpha + bg * (1 - alpha)) + 0.0722 * lin(sb * alpha + bb * (1 - alpha))
							local a, b = luminance(ink, theme), heated
							if a < b then a, b = b, a end
							low = math.min(low, (a + 0.05) / (b + 0.05))
						end
					end
					low = math.floor(low * 100 + 0.5) / 100
					truthy(low >= rule[ink], id .. " " .. theme .. " " .. ink .. " " .. low)
					row[#row + 1] = it_(low)
				end
				if id ~= "standard" then
					contains(text, string.format("| `%s` · %s | %s |", id, names[theme], table.concat(row, " | ")))
				end
			end
		end
	end)

	it("keep SAFE, WARNING and DANGER, and WARD from the last two, 15 apart in their vision (AC-04)", function()
		local text = spec()
		for _, id in ipairs(PALETTES) do
			truthy(Th().SetPalette(id))
			for _, vision in ipairs(VISIONS) do
				local row = {}
				for _, pair in ipairs(PAIRS) do
					local d = apart(pair[1], pair[2], vision ~= "normal" and vision or nil)
					row[#row + 1] = it_(d, 1)
					for _, target in ipairs(FOR[id] or {}) do
						if target == vision then truthy(d >= 15, id .. " " .. vision .. " " .. pair[1] .. " " .. d) end
					end
				end
				T.log(string.format("      dE %s %s: %s", id, vision, table.concat(row, " / ")))
				contains(text, string.format("| `%s` | %s | %s |", id, VISION_WORD[vision], table.concat(row, " | ")))
			end
		end
	end)

	it("widen SAFE and DANGER, the pair that counts most, over the standard in the vision they are for", function()
		for id, visions in pairs(FOR) do
			for _, vision in ipairs(visions) do
				Th().SetPalette("standard")
				local before = apart("state-safe", "state-danger", vision)
				Th().SetPalette(id)
				truthy(apart("state-safe", "state-danger", vision) > before, id .. " " .. vision)
			end
		end
	end)

	it("SetPalette recolours every registered region at once, without /reload", function()
		local f = CreateFrame("Frame")
		local fill = f:CreateTexture()
		Th().Tint(fill, "state-danger")
		local badge = Mock.ns.Widgets.StateBadge(f, { state = "safe" })
		local heard = 0
		Mock.ns.Bus.On("THEME_CHANGED", function() heard = heard + 1 end)
		truthy(Th().SetPalette("redgreen"))
		eq(heard, 1)
		eq(Th().Palette(), "redgreen")
		eq(hexOf("state-safe"), "#0D7FF2")
		near3(fill, "state-danger")
		near3(badge.fill, "state-safe")
		falsy(Th().SetPalette("rainbow"))
		eq(Th().Palette(), "redgreen")
		truthy(Th().SetPalette("standard"))
		near3(fill, "state-danger")
		eq(hexOf("state-danger"), "#E5473C")
	end)

	it("follow the saved setting at once and through /reload, and Reset settings", function()
		truthy(C():Set("account.settings.palette", "blueyellow"))
		eq(Th().Palette(), "blueyellow")
		Mock.Reload()
		eq(Th().Palette(), "blueyellow")
		C():ResetSettings()
		eq(Th().Palette(), "standard")
	end)

	it("the state words and icons do not change with the palette (ST-02)", function()
		for _, id in ipairs(PALETTES) do
			Th().SetPalette(id)
			for _, state in ipairs(Th().STATE_ORDER) do
				eq(Th().State(state).icon, "state-" .. state, id)
				eq(Th().State(state).token, "state-" .. state, id)
			end
		end
	end)
end)

describe("the palettes with the accessibility switch off", function()
	before_boot(function(M)
		M.features = { accessibility = false }
		M.saved = { AzerothThreatwardenDB = { schema = 7, settings = { palette = "redgreen" } } }
	end)

	it("are standard, whatever is saved", function()
		eq(Th().Palette(), "standard")
		eq(hexOf("state-safe"), "#299159")
		truthy(C():Set("account.settings.palette", "blueyellow"))
		eq(Th().Palette(), "standard")
	end)
end)

describe("the plate tokens (SPEC-10 §8, M14.5)", function()
	local PALETTES = { "standard", "redgreen", "blueyellow" }
	local VALUES = {   -- the table of SPEC-10 §8
		standard = { ["plate-hostile"] = "#D8402F", ["plate-neutral"] = "#E3B91C", ["plate-unknown"] = "#6F819A" },
		redgreen = { ["plate-hostile"] = "#D55E00", ["plate-neutral"] = "#F0E442", ["plate-unknown"] = "#828282" },
		blueyellow = { ["plate-hostile"] = "#E8392B", ["plate-neutral"] = "#F2C94C", ["plate-unknown"] = "#828282" },
	}
	local FILLS = { "plate-hostile", "plate-neutral", "plate-tapped", "plate-unknown", "plate-cast",
		"plate-cast-locked", "plate-cast-cooling", "plate-cast-unknown" }
	before_boot(function(M) M.features = { accessibility = true } end)

	it("has every token in every palette, outside the themes, with the values of the specification", function()
		deepEq(Th().PLATE_TOKENS, { "plate-hostile", "plate-neutral", "plate-tapped", "plate-unknown", "plate-cast",
			"plate-cast-locked", "plate-cast-cooling", "plate-cast-unknown", "plate-back", "plate-disc" })
		for _, id in ipairs(PALETTES) do
			local p = Th().PLATE_PALETTES[id]
			notNil(p, id)
			local n = 0
			for _ in pairs(p) do n = n + 1 end
			eq(n, #Th().PLATE_TOKENS, id)
			truthy(Th().SetPalette(id))
			for _, token in ipairs(Th().PLATE_TOKENS) do
				notNil(p[token], id .. " " .. token)
				for _, theme in ipairs(THEMES) do
					isNil(Th().themes[theme][token], theme .. " " .. token)
					deepEq({ Th().Color(token, theme) }, p[token], token .. " is the same in " .. theme)
				end
			end
			for token, value in pairs(VALUES[id]) do eq(hexOf(token), value, id .. " " .. token) end
			eq(hexOf("plate-tapped"), "#9E9E9E"); eq(hexOf("plate-cast"), "#6FA8FF")
			eq(hexOf("plate-cast-locked"), "#9E9E9E"); eq(hexOf("plate-back"), "#0A0F14")
			eq(hexOf("plate-disc"), "#0A0F14")
			near(select(4, Th().Color("plate-back")), .80, 1e-6)
			near(select(4, Th().Color("plate-disc")), .92, 1e-6)
		end
		contains(readFile("docs/specs/SPEC-10-nameplates.md"), "| `plate-hostile` | `#D8402F` | `#D55E00` | `#E8392B` |")
	end)

	it("reaches 3:1 on the back and the disc in every palette, red and yellow apart without hue", function()
		for _, id in ipairs(PALETTES) do
			Th().SetPalette(id)
			for _, fill in ipairs(FILLS) do
				for _, back in ipairs({ "plate-back", "plate-disc" }) do
					local c = contrast(fill, back)
					truthy(c >= 3, id .. " " .. fill .. " on " .. back .. ": " .. c)
				end
			end
			local apart = math.abs(luminance("plate-hostile") - luminance("plate-neutral"))
			truthy(apart >= 0.15, id .. " hostile and neutral: " .. apart)
		end
	end)

	it("gives the four looks of a cast a dark symbol that reads, and their own colours (M18.9, SPEC-10 §7.1)", function()
		local LOOKS = { "plate-cast", "plate-cast-cooling", "plate-cast-locked", "plate-cast-unknown" }
		local WANT = { standard = { "#6FA8FF", "#FFD84D", "#9E9E9E", "#B79CFF" },
			redgreen = { "#6FA8FF", "#D8B448", "#9E9E9E", "#A884CC" },
			blueyellow = { "#6FA8FF", "#FCE43C", "#9E9E9E", "#B79CFF" } }
		for _, id in ipairs(PALETTES) do
			Th().SetPalette(id)
			for i, token in ipairs(LOOKS) do
				eq(hexOf(token), WANT[id][i], id .. " " .. token)
				local c = contrast(token, "plate-disc")
				truthy(c >= 4.5, id .. " the symbol on " .. token .. ": " .. c)
			end
		end
	end)

	it("reaches 3:1 with the five state fills, which the health may take (SPEC-10 §15.6)", function()
		for _, id in ipairs(PALETTES) do
			Th().SetPalette(id)
			for _, state in ipairs(STATES) do
				for _, back in ipairs({ "plate-back", "plate-disc" }) do
					local c = contrast(state, back)
					truthy(c >= 3, id .. " " .. state .. " on " .. back .. ": " .. c)
				end
			end
		end
	end)

	it("keeps the texts readable on their halo (bg) in every theme: 4.5:1", function()
		for _, theme in ipairs(THEMES) do
			for _, ink in ipairs({ "text-1", "text-2", "text-3" }) do
				local c = contrast(ink, "bg", theme)
				truthy(c >= 4.5, theme .. " " .. ink .. ": " .. c)
			end
		end
	end)

	it("has the fonts of the plates", function()
		deepEq(Th().fontSpecs.PlateName, { "textMedium", 10 })
		deepEq(Th().fontSpecs.PlateLevel, { "text", 9 })
		notNil(Th().Font("PlateName")); notNil(Th().Font("PlateLevel"))
	end)
end)

describe("the threat on the plates in the themes and palettes (M15.3)", function()
	before_boot(function(M) M.features = { plates = true, platethreat = true, accessibility = true, multitarget = false } end)

	local function draw()
		Mock.units.Add("orc", { name = "Orc", hostile = true })
		Mock.plates.Show("nameplate1", "orc")
		local slot = { state = "DANGER", reason = false, holds = true, number = 95, numberKind = "percent", arrow = "up",
			low = false, timeIn = false, predict = false }
		local PT = Mock.ns.PlateThreat
		PT.Of = function() return slot end
		Mock.ns.Bus.Emit("PLATE_THREAT_CHANGED", "nameplate1")
		return Mock.ns.PlateFrames.ForUnit("nameplate1").threat
	end

	it("repaints the pill with the palette and the texts with the theme, with the contour in bg", function()
		local t = draw()
		for _, palette in ipairs({ "standard", "redgreen", "blueyellow" }) do
			truthy(Mock.ns.Config:Set("account.settings.palette", palette), palette)
			deepEq({ t.badge.fill:GetVertexColor() }, { Th().Color("state-danger") }, palette)
			deepEq({ t.badge.label:GetTextColor() }, { Th().Color("on-state") }, palette)
		end
		for _, theme in ipairs(THEMES) do
			truthy(Th().Set(theme), theme)
			deepEq({ t.number.region:GetTextColor() }, { Th().Color("text-1") }, theme)
			deepEq({ t.number.copies[1]:GetTextColor() }, { Th().Color("bg") }, theme)
			deepEq({ t.arrow.region:GetVertexColor() }, { Th().Color("text-2") }, theme)
			deepEq({ t.arrow.copies[1]:GetVertexColor() }, { Th().Color("bg") }, theme)
		end
		eq(#Mock.errors, 0)
	end)
end)

describe("the call icon tokens (SPEC-10 §16.9, M18.3)", function()
	local PALETTES = { "standard", "redgreen", "blueyellow" }
	before_boot(function(M) M.features = { accessibility = true } end)

	it("has one token per icon of the glossary in every palette, outside the themes", function()
		local expected = {}
		for _, id in ipairs(A().CallIcons.ORDER) do expected[#expected + 1] = "call-" .. id end
		deepEq(Th().CALL_TOKENS, expected)
		for _, id in ipairs(PALETTES) do
			local p = Th().CALL_PALETTES[id]
			notNil(p, id)
			local n = 0
			for _ in pairs(p) do n = n + 1 end
			eq(n, #Th().CALL_TOKENS, id)
			truthy(Th().SetPalette(id))
			for _, token in ipairs(Th().CALL_TOKENS) do
				notNil(p[token], id .. " " .. token)
				for _, theme in ipairs(THEMES) do
					isNil(Th().themes[theme][token], theme .. " " .. token)
					deepEq({ Th().Color(token, theme) }, p[token], token .. " is the same in " .. theme)
				end
			end
		end
	end)

	it("reaches 3:1 on the back of a plate and on the window, in every theme and palette", function()
		for _, id in ipairs(PALETTES) do
			Th().SetPalette(id)
			for _, token in ipairs(Th().CALL_TOKENS) do
				local c = contrast(token, "plate-back")
				truthy(c >= 3, id .. " " .. token .. " on plate-back: " .. c)
				for _, theme in ipairs(THEMES) do
					-- the window's background, and the two surfaces of a row of the Dungeon Focus
					for _, back in ipairs({ "bg", "surface-1", "surface-2" }) do
						c = contrast(token, back, theme)
						truthy(c >= 3, id .. " " .. theme .. " " .. token .. " on " .. back .. ": " .. c)
					end
				end
			end
		end
	end)

	it("never looks like a state: far from the four fills of its palette, and apart from the other icons", function()
		for _, id in ipairs(PALETTES) do
			Th().SetPalette(id)
			for i, token in ipairs(Th().CALL_TOKENS) do
				for _, state in ipairs(STATES) do
					truthy(distance(token, state) >= 20, id .. " " .. token .. " " .. state .. ": " .. distance(token, state))
				end
				for j = i + 1, #Th().CALL_TOKENS do
					local other = Th().CALL_TOKENS[j]
					truthy(distance(token, other) >= 20, id .. " " .. token .. " " .. other .. ": " .. distance(token, other))
				end
			end
		end
	end)

	it("has the values of the glossary table of SPEC-10 §16.9", function()
		local text = readFile("docs/specs/SPEC-10-nameplates.md")
		for i, id in ipairs(A().CallIcons.ORDER) do
			local values = {}
			for _, palette in ipairs(PALETTES) do
				Th().SetPalette(palette)
				values[#values + 1] = "`" .. hexOf("call-" .. id) .. "`"
			end
			local row = text:match("\n| " .. i .. " | `" .. id .. "` |([^\n]*)")
			notNil(row, id)
			contains(row, table.concat(values, " | "), id)
		end
	end)

	it("follows the palette at once, without /reload", function()
		local f = CreateFrame("Frame")
		local icon = f:CreateTexture()
		Th().Tint(icon, "call-wave")
		for _, id in ipairs({ "redgreen", "blueyellow", "standard" }) do
			truthy(Th().SetPalette(id))
			near3(icon, "call-wave")
			local r, g, b = icon:GetVertexColor()
			near(r, Th().CALL_PALETTES[id]["call-wave"][1], 1e-6, id)
			near(g, Th().CALL_PALETTES[id]["call-wave"][2], 1e-6, id)
			near(b, Th().CALL_PALETTES[id]["call-wave"][3], 1e-6, id)
		end
	end)
end)

-- M19.2 (SPEC-08 §11.2 LOC-05, LOC-06, ADR 0029, SPEC-09 Q117, Q119): a font per script.
describe("the scripts and their fonts (LOC-05, LOC-06)", function()
	local function Th() return Mock.ns.Theme end
	local function Lc() return Mock.ns.Locale end
	-- the file of the font object `id`, without its folder
	local function file(id) return (Th().fontPaths[id]:match("([^\\]+)$")) end
	-- applies `code` as the active language (a table of its own) and builds the fonts again
	local function use(code, source)
		if not Lc().Strings(code) then Lc().Register(code, { LANGUAGE_NAME = code }) end
		Lc().Apply(code)
		Th().SetupFonts(source or "addon")
	end

	it("give every script a candidate for every role, and every candidate is a font of the addon or the game's", function()
		local A = Mock.ns.Assets
		for script, roles in pairs(Th().SCRIPT_FONTS) do
			for _, role in ipairs(Th().FONT_ROLES) do
				local list = roles[role]
				truthy(list and #list >= 1, script .. " " .. role)
				for _, candidate in ipairs(list) do
					truthy(candidate == "game" or A.fonts[candidate] ~= nil, script .. " " .. role .. " " .. candidate)
				end
			end
		end
		for code, script in pairs(Th().SCRIPT_OF) do notNil(Th().SCRIPT_FONTS[script], code .. " " .. script) end
		for _, spec in pairs(Th().fontSpecs) do contains(Th().FONT_ROLES, spec[1]) end
	end)

	it("give every registered language a script, Latin unless it is listed", function()
		for _, code in ipairs(Mock.ns.Config.LANGUAGES) do
			if code ~= "auto" then notNil(Th().SCRIPT_FONTS[Th().ScriptOf(code)], code) end
		end
		eq(Th().ScriptOf("enUS"), "latin"); eq(Th().ScriptOf("itIT"), "latin"); eq(Th().ScriptOf("deDE"), "latin")
		eq(Th().ScriptOf("ruRU"), "cyrillic"); eq(Th().ScriptOf("koKR"), "hangul"); eq(Th().ScriptOf("jaJP"), "japanese")
	end)

	it("leave English and Italian on a Latin client with the fonts of before", function()
		for _, code in ipairs({ "enUS", "itIT" }) do
			use(code)
			eq(Th().fontScript, "latin")
			eq(file("Body"), "Outfit-Regular.ttf"); eq(file("H1"), "Outfit-SemiBold.ttf")
			eq(file("Display"), "Orbitron-Bold.ttf"); eq(file("Mono"), "JetBrainsMono-Regular.ttf")
			for id in pairs(Th().fontSpecs) do eq(Th().fontStatus[id], "addon", code .. " " .. id) end
		end
	end)

	it("give a test language of each script its fonts", function()
		local expected = {
			roRO = { "NotoSans-Regular.ttf", "NotoSans-SemiBold.ttf", "NotoSans-Regular.ttf" },
			viVN = { "NotoSans-Regular.ttf", "NotoSans-SemiBold.ttf", "NotoSans-Regular.ttf" },
			elGR = { "NotoSans-Regular.ttf", "NotoSans-SemiBold.ttf", "NotoSans-Regular.ttf" },
			ukUA = { "NotoSans-Regular.ttf", "NotoSans-SemiBold.ttf", "NotoSans-Regular.ttf" },
			jaJP = { "NotoSansJP-Regular.ttf", "NotoSansJP-SemiBold.ttf", "NotoSansJP-Regular.ttf" },
			-- ADR 0035: on a Latin client the bundled Noto Sans SC / KR (one weight for every role) come before the game's
			zhCN = { "NotoSansSC-Regular.ttf", "NotoSansSC-Regular.ttf", "NotoSansSC-Regular.ttf" },
			zhTW = { "blei00d.TTF", "bHEI01B.TTF", "blei00d.TTF" },
			koKR = { "NotoSansKR-Regular.ttf", "NotoSansKR-Regular.ttf", "NotoSansKR-Regular.ttf" },
		}
		for code, files in pairs(expected) do
			use(code)
			eq(Th().fontScript, Th().ScriptOf(code), code)
			deepEq({ file("Body"), file("Display"), file("Mono") }, files, code)
			local mono = files[1]:gsub("Regular", "Medium"):gsub("JP%-Medium", "JP-Regular")
			if files[1]:find("NotoSansKR") or files[1]:find("NotoSansSC") then mono = files[1] end
			eq(file("RowMono"), mono, code)
		end
		use("zhTW")
		eq(Th().fontStatus.Body, "game", "the traditional Chinese font is the game's alone")
		use("koKR")
		eq(Th().fontStatus.Body, "addon", "the Korean font is the bundled one on a Latin client")
		use("jaJP")
		eq(Th().fontStatus.Body, "addon")
	end)

	it("draw the titles of a Latin language Orbitron cannot write in Outfit SemiBold (DISPLAY_FALLBACK)", function()
		-- since M19.7 Polish is in the list itself (tools/check_fonts.py decides it)
		truthy(Th().DISPLAY_FALLBACK.plPL)
		use("plPL")
		eq(file("Display"), "Outfit-SemiBold.ttf"); eq(file("DisplaySmall"), "Outfit-SemiBold.ttf")
		eq(file("Body"), "Outfit-Regular.ttf")
		use("enUS")
		eq(file("Display"), "Orbitron-Bold.ttf")
	end)

	it("fall to the next candidate, then to the game's font, when a file does not load", function()
		Mock.missingFonts[Mock.ns.Assets.fonts.noto.path] = true
		use("ruRU")
		eq(file("Body"), "FRIZQT___CYR.TTF", "the game's Cyrillic font after Noto Sans [probe P18]")
		eq(Th().fontStatus.Body, "game")
		eq(file("H1"), "NotoSans-SemiBold.ttf")
		Mock.missingFonts["Fonts\\FRIZQT___CYR.TTF"] = true
		use("ruRU")
		eq(file("Body"), "FRIZQT__.TTF", "at last the game's own font, as before M19")
	end)

	it("with Font: game use the game's font of the script's alphabet, and the addon's where the game has none", function()
		use("ukUA", "game")
		eq(file("Body"), "FRIZQT___CYR.TTF")
		use("elGR", "game")
		eq(file("Body"), "NotoSans-Regular.ttf", "the game has no Greek font")
		use("enUS", "game")
		eq(file("Body"), "FRIZQT__.TTF")
	end)

	it("say which languages can be drawn on this client (Q117), and remember it per script", function()
		truthy(Th().LanguageUsable("ruRU")); truthy(Th().LanguageUsable("deDE")); truthy(Th().LanguageUsable("koKR"))
		Mock.missingFonts["Fonts\\2002.TTF"] = true
		truthy(Th().LanguageUsable("koKR"), "known already")
		Th().ForgetScripts()
		-- ADR 0035: the bundled Noto Sans KR is the candidate after the game's file, so Korean can still be drawn
		truthy(Th().LanguageUsable("koKR"))
		Mock.missingFonts[Mock.ns.Assets.fonts.notoKR.path] = true
		Th().ForgetScripts()
		local ok, why = Th().LanguageUsable("koKR")
		falsy(ok); eq(why, "LANGUAGE_NO_FONT")
		truthy(Th().LanguageUsable("zhCN"))
		Mock.missingFonts[Mock.ns.Assets.fonts.notoSC.path] = true
		Mock.missingFonts["Fonts\\ARKai_T.ttf"] = true
		Th().ForgetScripts()
		falsy(Th().LanguageUsable("zhCN"))
		truthy(Th().LanguageUsable("zhTW"), "the game's traditional font loads")
	end)
end)

describe("an English interface on a client of another script (SPEC-09 Q119)", function()
	local function Th() return Mock.ns.Theme end
	local function file(id) return (Th().fontPaths[id]:match("([^\\]+)$")) end

	for locale, files in pairs({
		ruRU = { "cyrillic", "NotoSans-Regular.ttf", "NotoSans-SemiBold.ttf" },
		koKR = { "hangul", "2002.TTF", "2002B.TTF" },
		zhCN = { "hans", "ARKai_T.ttf", "ARKai_C.ttf" },
		zhTW = { "hant", "blei00d.TTF", "bHEI01B.TTF" },
	}) do
		it("draws with the fonts of that script on a " .. locale .. " client, so names are never boxes", function()
			-- English chosen: since M19.5 a Russian client has its own language, which Automatic would pick
			boot(function(M)
				M.player.locale = locale
				M.saved = { AzerothThreatwardenDB = { schema = 1, settings = { language = "enUS" } } }
			end)
			eq(Mock.ns.Locale.Active(), "enUS")
			eq(Th().fontScript, files[1])
			eq(file("Body"), files[2]); eq(file("Display"), files[3])
			contains(Mock.ns.Diagnostics.Report(), "script " .. files[1])
		end)
	end

	it("on a Korean client the game's font is the client's own (STANDARD_TEXT_FONT)", function()
		boot(function(M) M.player.locale = "koKR" end)
		eq(Th().fontPaths.Body, STANDARD_TEXT_FONT)
		eq(Th().fontStatus.Body, "game")
	end)

	it("the saved language's script wins over the client's, and the fonts follow it at login", function()
		boot(function(M)
			M.player.locale = "ruRU"
			M.OnFilesLoaded(function()
				M.ns.Locale.Register("jaJP", { LANGUAGE_NAME = "日本語", LANGUAGE_NAME_EN = "Japanese" })
				local list = M.ns.Config.LANGUAGES
				list[#list + 1] = "jaJP"
			end)
			M.saved = { AzerothThreatwardenDB = { schema = 1, settings = { language = "jaJP" } } }
		end)
		eq(Mock.ns.Locale.Active(), "jaJP")
		eq(Th().fontScript, "japanese")
		eq(file("Body"), "NotoSansJP-Regular.ttf")
	end)
end)

-- The logo behind the What's new popup (M25.5, SPEC-13 §8, ui-style §3.16): at 18 % every text keeps its contrast over every
-- pixel of the texture that ships, in the three themes.
describe("the text over the logo of the What's new popup (ui-style §3.16)", function()
	local FILE = "AzerothThreatwarden_News/Media/logo_news_256.tga"

	-- The colours the logo gives the card: every different pixel of the file over `surface-1`, with its own alpha times 0.18.
	local function under(theme)
		local data = readFile(FILE)
		truthy(data, FILE .. " is there")
		local skip, width, height, depth = data:byte(1), data:byte(13) + data:byte(14) * 256, data:byte(15) + data:byte(16) * 256,
			data:byte(17)
		eq(data:byte(3), 2, "an uncompressed true-colour image, as the other textures")
		eq(depth, 32)
		eq(width, 256)
		eq(height, 256)
		local sr, sg, sb = Th().Color("surface-1", theme)
		local seen, out = {}, {}
		for at = 19 + skip, 18 + skip + width * height * 4, 4 do
			local pixel = data:sub(at, at + 3)
			if not seen[pixel] then
				seen[pixel] = true
				local b, g, r, a = pixel:byte(1, 4)
				local k = a / 255 * 0.18
				local function eight(card, pic) return math.floor((card * 255) * (1 - k) + pic * k + 0.5) / 255 end   -- the screen has 8 bits
				out[#out + 1] = { eight(sr, r), eight(sg, g), eight(sb, b) }
			end
		end
		return out
	end

	local function lin(c) if c <= 0.04045 then return c / 12.92 end return ((c + 0.055) / 1.055) ^ 2.4 end
	local function lum(r, g, b) return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b) end
	local function ratio(a, b)
		if a < b then a, b = b, a end
		return (a + 0.05) / (b + 0.05)
	end

	-- ui-style §3.16, "Contrasto del testo sul logo": the pixel that is worst for each ink, in each theme
	local TABLE = {
		nebula = { ["text-1"] = 10.34, ["text-2"] = 6.24, ["accent-text"] = 5.05, ["text-3"] = 3.88 },
		warden = { ["text-1"] = 8.14, ["text-2"] = 5.80, ["accent-text"] = 5.13, ["text-3"] = 3.86 },
		aurora = { ["text-1"] = 11.63, ["text-2"] = 5.72, ["accent-text"] = 4.77, ["text-3"] = 4.07 },
	}

	for _, theme in ipairs(THEMES) do
		it(theme .. ": every text keeps 4.5:1 and the dots 3:1 over the worst pixel, the numbers of the specification", function()
			local pixels = under(theme)
			truthy(#pixels > 1000, "a picture with many different pixels: " .. #pixels)
			local lums = {}
			for i, p in ipairs(pixels) do lums[i] = lum(p[1], p[2], p[3]) end
			for token, written in pairs(TABLE[theme]) do
				local own = luminance(token, theme)
				local low
				for _, l in ipairs(lums) do
					local c = ratio(own, l)
					low = low and math.min(low, c) or c
				end
				truthy(low >= (token == "text-3" and 3 or 4.5), theme .. " " .. token .. " " .. low)
				near(low, written, 0.01, theme .. " " .. token .. " is " .. low .. ", the specification says " .. written)
			end
			-- the circles of the pieces and of the steps, and the button, are opaque over the logo
			truthy(contrast("accent-text", "secondary-container", theme) >= 4.5)
			truthy(contrast("on-accent", "accent", theme) >= 4.5)
		end)
	end

	it("is the 256 KB picture of the specification, a header, the pixels and the footer of a TGA", function()
		local size = #readFile(FILE)
		truthy(size >= 18 + 256 * 256 * 4 and size <= 18 + 256 * 256 * 4 + 64, tostring(size))
	end)
end)
