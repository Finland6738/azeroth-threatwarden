-- UI/Widgets/ (docs/specs/ui-style.md 3 and 4.2): every component of the kit, the threat bar and the state badge in
-- every state, in both languages, and the diagnostic box drawn with them.

local function A() return AzerothThreatwarden end
local function W() return A().Widgets end
local function Th() return A().Theme end
local function C() return Mock.ns.Config end
local function parent() return CreateFrame("Frame") end

local function tinted(region, token)
	local r, g, b = region:GetVertexColor()
	local er, eg, eb = Th().Color(token)
	near(r, er, 1e-6, token); near(g, eg, 1e-6, token); near(b, eb, 1e-6, token)
end
local function tintedAll(pill, token)
	for _, t in ipairs(pill.parts) do tinted(t, token) end
end
local function inked(fs, token)
	local r, g, b = fs:GetTextColor()
	local er, eg, eb = Th().Color(token)
	near(r, er, 1e-6, token); near(g, eg, 1e-6, token); near(b, eb, 1e-6, token)
end
-- the theme and animations off, so that a value is read where it ends
local function still() C():Set("account.settings.animations", false) end

describe("button", function()
	it("takes the tokens of its style and only the primary and neon ones glow", function()
		local primary = W().Button(parent(), { text = "Go", style = "primary" })
		tinted(primary.fill, "accent"); inked(primary.label, "on-accent"); truthy(primary.glow)
		local neon = W().Button(parent(), { style = "neon" })
		tinted(neon.ring, "neon"); truthy(neon.glow)
		falsy(W().Button(parent(), { style = "secondary" }).glow)
		local ghost = W().Button(parent(), { style = "ghost" })
		falsy(ghost.fill); falsy(ghost.ring)
	end)

	it("fits its text unless given a width, runs onClick, and a disabled one dims", function()
		local n = 0
		local b = W().Button(parent(), { text = "A longer label", onClick = function() n = n + 1 end })
		eq(b:GetWidth(), #"A longer label" * 6 + 32)
		b:SetLabel("Hi"); eq(b:GetWidth(), 64); eq(b:GetLabel(), "Hi")
		b:Click(); eq(n, 1)
		b:SetEnabled(false); near(b:GetAlpha(), 0.45, 1e-9)
		b:Click(); eq(n, 1)
		eq(W().Button(parent(), { width = 150, text = "x" }):GetWidth(), 150)
	end)

	it("hover and press lay white over the shape", function()
		still()
		local b = W().Button(parent(), { text = "Go" })
		Mock.RunScript(b, "OnEnter"); near(b.over:GetAlpha(), 0.08, 1e-9)
		Mock.RunScript(b, "OnMouseDown"); near(b.over:GetAlpha(), 0.12, 1e-9)
		Mock.RunScript(b, "OnMouseUp"); near(b.over:GetAlpha(), 0.08, 1e-9)
		Mock.RunScript(b, "OnLeave"); eq(b.over:GetAlpha(), 0)
	end)
end)

describe("card and badge", function()
	it("a card with hover takes the strong border", function()
		local c = W().Card(parent(), { hover = true })
		Mock.RunScript(c, "OnEnter"); tinted(c.parts.ring, "border-strong")
		Mock.RunScript(c, "OnLeave"); tinted(c.parts.ring, "border-subtle")
	end)

	it("a badge fits its text and takes its tone", function()
		local b = W().Badge(parent(), "QZ1", "ok")
		eq(b:GetWidth(), #"QZ1" * 6 + 20)
		b:SetBadge("A longer badge text", "warn")
		eq(b:GetWidth(), #"A longer badge text" * 6 + 20); inked(b.label, "warn")
	end)
end)

describe("tabs and segmented", function()
	local function tabs(opts, seen)
		return W().Tabs(parent(), { { id = "monitor", text = "Monitor" }, { id = "settings", text = "Settings" },
			{ id = "reports", text = "Reports" } }, function(id) if seen then seen[#seen + 1] = id end end, opts)
	end

	it("are 36 pt wide and 24 pt compact, with their own font", function()
		eq(tabs():GetHeight(), 36)
		local compact = tabs({ compact = true })
		eq(compact:GetHeight(), 24)
		eq(compact.buttons.monitor.label:GetFontObject(), Th().Font("TabCompact"))
		eq(tabs().buttons.monitor.label:GetFontObject(), Th().Font("Tab"))
	end)

	it("select a tab once per change, put the 2 pt indicator under it and hide a tab", function()
		still()
		local seen = {}
		local bar = tabs(nil, seen)
		truthy(bar:Select("monitor")); truthy(bar:Select("monitor")); truthy(bar:Select("settings"))
		deepEq(seen, { "monitor", "settings" })
		eq(bar.indicator:GetHeight(), 2)
		local _, _, _, x = bar.indicator:GetPoint(1)
		eq(x, bar.buttons.settings.x + 4)
		inked(bar.buttons.settings.label, "text-1"); inked(bar.buttons.monitor.label, "text-3")
		falsy(bar:Select("nope"))
		bar:SetTabShown("settings", false)
		eq(bar:Active(), "monitor"); falsy(bar:Select("settings"))
		eq(bar.buttons.reports.x, bar.buttons.monitor.w + 4, "the tabs close the gap")
		bar:SetTabText("reports", "Rapporti combattimento")
		eq(bar.buttons.reports.w, #"Rapporti combattimento" * 6 + 32)
	end)

	it("a segmented selector selects one, clears and locks", function()
		local seen = {}
		local seg = W().Segmented(parent(), { { id = "a", text = "Nebula" }, { id = "b", text = "Warden" } },
			function(id) seen[#seen + 1] = id end)
		truthy(seg:Select("a")); truthy(seg:Select("b")); truthy(seg:Select("b"))
		deepEq(seen, { "a", "b" })
		inked(seg.buttons.b.label, "text-1")
		seg:Clear(); falsy(seg:Active())
		seg:SetEnabled(false); falsy(seg.buttons.a:IsEnabled())
	end)
end)

describe("a segmented selector that wraps (the languages, SPEC-08 LOC-01)", function()
	it("keeps one row when the segments fit, and takes more rows when they do not", function()
		local items = {}
		for i = 1, 6 do items[i] = { id = "l" .. i, text = "Language " .. i } end
		local seg = AzerothThreatwarden.Widgets.Segmented(UIParent, items, nil, { wrap = true })
		seg:Reflow(2000)
		eq(seg:GetHeight(), 32)
		seg:Reflow(200)
		truthy(seg:GetHeight() > 32)
		truthy(seg:GetWidth() <= 200)
		for _, b in pairs(seg.buttons) do
			local _, _, _, x, y = b:GetPoint(1)
			truthy(x + b:GetWidth() <= 200 and -y + 24 <= seg:GetHeight(), b.label:GetText())
		end
		isNil(AzerothThreatwarden.Widgets.Segmented(UIParent, items).Reflow)
	end)
end)

describe("title bar", function()
	it("wide: 52 pt, the logo at 24 pt, the title in the display face and the neon glow", function()
		local closed = 0
		local bar = W().TitleBar(parent(), { title = "Threatwarden", subtitle = "v1", onClose = function() closed = closed + 1 end })
		eq(bar:GetHeight(), 52); eq(bar.logo:GetWidth(), 24)
		eq(bar.logo:GetTexture(), A().Assets.logos.logo_64.path)
		eq(bar.title:GetFontObject(), Th().Font("Display")); eq(bar.subtitle:GetText(), "v1")
		truthy(bar.logoGlow)
		bar.close:Click(); eq(closed, 1)
	end)

	it("compact: 28 pt, the logo at 18 pt, DisplaySmall and no glow", function()
		local bar = W().TitleBar(parent(), { compact = true, title = "THREATWARDEN", closeLabel = "Close" })
		eq(bar:GetHeight(), 28); eq(bar.logo:GetWidth(), 18)
		eq(bar.title:GetFontObject(), Th().Font("DisplaySmall"))
		isNil(bar.logoGlow); isNil(bar.subtitle)
		Mock.RunScript(bar.close, "OnEnter")
		deepEq(W().Tooltip.Lines(), { "Close" })
	end)
end)

describe("dialog", function()
	it("is modal with a veil, and closes with Esc", function()
		local d = W().Dialog(nil, "AzerothThreatwardenTestDialog")
		truthy(d.veil); ne(d.card, d); falsy(d:IsShown())
		d:Open(); truthy(d:IsShown())
		d:Close(); falsy(d:IsShown())
		d:Open()
		Mock.PressEscape()
		falsy(d:IsShown())
	end)

	it("without a veil it is the card itself, which can be moved", function()
		local d = W().Dialog(nil, "AzerothThreatwardenMovable", { veil = false, width = 300, height = 200 })
		eq(d.card, d); isNil(d.veil); eq(d:GetWidth(), 300)
		d:Open()
		Mock.RunScript(d, "OnDragStart"); truthy(Mock.Moving(d))
		Mock.RunScript(d, "OnDragStop"); falsy(Mock.Moving(d))
	end)
end)

describe("the edges of the controls and the colour of what is on (ui-style 4.3, 4.6, ADR 0032)", function()
	-- every control of the kit with an edge, and the region that draws it
	local function edges()
		return {
			switch = W().Switch(parent(), {}).ring, small = W().Switch(parent(), { small = true }).ring,
			select = W().Select(parent(), {}).ring, list = W().ChoiceList(parent(), {}).ring,
			field = W().EditBox(parent(), {}).ring, copy = W().CopyArea(parent(), {}).parts.ring,
			segmented = W().Segmented(parent(), { { id = "a", text = "A" } }).ring,
			button = W().Button(parent(), { style = "secondary" }).ring,
		}
	end

	it("draws every edge in outline, in the three themes", function()
		still()
		local all = edges()
		for _, theme in ipairs({ "nebula", "aurora", "warden" }) do
			Th().Apply(theme)
			for name, edge in pairs(all) do
				if edge.parts then tintedAll(edge, "outline") else tinted(edge, "outline") end
			end
		end
		near(Mock.Fill(W().Slider(parent(), {}).track)[1], (Th().Color("outline")), 1e-6)
	end)

	it("keeps the decorative borders of cards and dialogs", function()
		tinted(W().Card(parent(), {}).parts.ring, "border-subtle")
		tinted(W().Dialog(parent(), "AZTWTestEdge", {}).card.parts.ring, "border")
	end)

	it("shows what is on in the theme's colour by default and in teal when asked, at once, in every theme", function()
		still()
		local s = W().Switch(parent(), { on = true })
		local off = W().Switch(parent(), {})
		local field = W().EditBox(parent(), {})
		field:SetFocus()
		local seg = W().Segmented(parent(), { { id = "a", text = "A" }, { id = "b", text = "B" } })
		seg:Select("a")
		local sel = W().Select(parent(), { choices = { { id = "a", text = "One" } } })
		sel:Open()
		local primary = W().Button(parent(), { style = "primary" })
		local tabs = W().Tabs(parent(), { { id = "a", text = "A" } })
		for _, case in ipairs({ { "teal", "control-active", "surface-1", "control-active", "surface-1" },
			{ "theme", "accent", "on-accent", "raised", "text-1" } }) do
			truthy(C():Set("account.settings.activeColour", case[1]) or case[1] == "theme")
			eq(Th().ActiveColour(), case[1])
			for _, theme in ipairs({ "aurora", "warden", "nebula" }) do
				Th().Apply(theme)
				tintedAll(s.track, case[2]); tintedAll(s.ring, case[2]); tinted(s.thumb, case[3])
				tinted(field.ring, case[2]); tinted(sel.ring, case[2])
				tinted(seg.thumb, case[4]); inked(seg.buttons.a.label, case[5])
				inked(seg.buttons.b.label, "text-3")
				tintedAll(off.track, "surface-3"); tintedAll(off.ring, "outline")
				tinted(primary.fill, "accent")
				near(Mock.Fill(tabs.indicator)[1], (Th().Color("accent")), 1e-6, "the tabs keep the accent")
			end
		end
	end)

	it("a badge lies on a surface of its own, so that its word reads the same anywhere", function()
		local badge = W().Badge(parent(), "Live", "ok")
		tinted(badge.base, "surface-1")
		tinted(badge.fill, "ok")
		near(select(4, badge.fill:GetVertexColor()), 0.16, 1e-6)
	end)

	it("the chosen row of a list is secondary-container, with its dot", function()
		local list = W().ChoiceList(parent(), { rows = 2 })
		list:SetChoices({ { id = "a", text = "A", note = "n" }, { id = "b", text = "B", note = "n" } })
		list:Select("a")
		inked(list.rows[1].label, "on-secondary-container"); inked(list.rows[1].note, "on-secondary-container")
		inked(list.rows[2].label, "text-2"); inked(list.rows[2].note, "text-3")
	end)
end)

describe("fields and controls", function()
	it("a switch flips on click and reports it", function()
		still()
		local seen = {}
		local s = W().Switch(parent(), { onChange = function(on) seen[#seen + 1] = on end })
		falsy(s:IsOn())
		tintedAll(s.ring, "outline")
		s:Click(); truthy(s:IsOn()); tintedAll(s.track, "accent"); tintedAll(s.ring, "accent"); tinted(s.thumb, "on-accent")
		s:Click(); falsy(s:IsOn())
		s:SetOn(true, true)
		deepEq(seen, { true, false })
		s:SetEnabled(false); s:Click(); truthy(s:IsOn())
	end)

	it("a switch is a fully round pill: 34 x 18, 28 x 16 small, caps and strip meeting exactly", function()
		still()
		for _, case in ipairs({ { {}, 34, 18, 14 }, { { small = true }, 28, 16, 12 } }) do
			local s = W().Switch(parent(), case[1])
			eq(s:GetWidth(), case[2]); eq(s:GetHeight(), case[3])
			for _, pill in ipairs({ s.ring, s.track }) do
				local p = pill.parts
				eq(#p, 3)
				eq(p[1]:GetHeight(), pill.h); eq(p[1]:GetWidth() * 2, pill.h, "ends fully round: radius is half the height")
				eq(Mock.Look(p[1]).texCoord[2], 0.5); eq(Mock.Look(p[3]).texCoord[1], 0.5)
				-- no gap, no overlap: the caps hold the pill's two edges (the track one point in), the strip the caps' inner ones
				local _, rel, relPoint, x = p[1]:GetPoint(1)
				truthy(rel == s and relPoint == "LEFT"); eq(x, pill.inset)
				_, rel, relPoint, x = p[3]:GetPoint(1)
				truthy(rel == s and relPoint == "RIGHT"); eq(x, -pill.inset)
				_, rel, relPoint = p[2]:GetPoint(1)
				truthy(rel == p[1] and relPoint == "RIGHT")
				_, rel, relPoint = p[2]:GetPoint(2)
				truthy(rel == p[3] and relPoint == "LEFT")
				-- so the pieces add up to the pill's width: 34 (or 28) for the outline, two less for the track
				local width = case[2] - 2 * pill.inset
				eq(p[1]:GetWidth() + (width - pill.h) + p[3]:GetWidth(), width)
			end
			eq(s.track.h, s.ring.h - 2); eq(s.track.inset, 1)
			eq(s.thumb:GetWidth(), case[4])
			-- the thumb keeps the same space on the three sides at both ends
			local inset = (case[3] - case[4]) / 2
			eq(select(4, s.thumb:GetPoint(1)), inset)
			s:SetOn(true, true)
			eq(select(4, s.thumb:GetPoint(1)), case[2] - inset - case[4])
		end
	end)

	it("a switch keeps a click area of 44 x 26 (32 x 18 small) and only one layer when on or disabled", function()
		still()
		local s, sm = W().Switch(parent(), {}), W().Switch(parent(), { small = true })
		deepEq({ s:GetHitRectInsets() }, { -5, -5, -4, -4 }); deepEq({ sm:GetHitRectInsets() }, { -2, -2, -1, -1 })
		eq(s:GetWidth() + 10, 44); eq(s:GetHeight() + 8, 26); eq(sm:GetWidth() + 4, 32); eq(sm:GetHeight() + 2, 18)
		truthy(s.track.capL:IsShown()); tintedAll(s.ring, "outline")
		s:SetEnabled(false)
		falsy(s.track.capL:IsShown()); falsy(s.track.strip:IsShown()); tintedAll(s.ring, "surface-3")
		s:SetEnabled(true)
		truthy(s.track.capR:IsShown()); tintedAll(s.ring, "outline")
		s:SetOn(true, true)
		falsy(s.track.strip:IsShown()); tintedAll(s.ring, "active")
		Th().Apply("aurora")
		tintedAll(s.ring, "active"); tinted(s.thumb, "on-active")
	end)

	it("a slider rounds to its step, clamps and tells the player's changes", function()
		local seen = {}
		local s = W().Slider(parent(), { min = 50, max = 200, step = 5, value = 100,
			onChange = function(v) seen[#seen + 1] = v end })
		s:Set(123); eq(s:GetValue(), 125)
		s:Set(999); eq(s:GetValue(), 200)
		s:Set(1); eq(s:GetValue(), 50)
		truthy(#seen >= 3)
	end)

	it("a select opens its list, chooses one and closes", function()
		still()
		local got
		local sel = W().Select(parent(), { placeholder = "?", choices = { { id = "a", text = "One" }, { id = "b", text = "Two" } },
			onSelect = function(id) got = id end })
		eq(sel.label:GetText(), "?")
		sel:Click(); truthy(sel:IsOpen())
		sel.list.rows[2]:Click()
		eq(got, "b"); eq(sel:Selected(), "b"); eq(sel.label:GetText(), "Two"); falsy(sel:IsOpen())
		sel:Open(); sel.catcher:Click(); falsy(sel:IsOpen())
		falsy(sel:Select("zzz"))
	end)

	it("a choice list scrolls the rows that do not fit", function()
		local choices = {}
		for i = 1, 10 do choices[i] = { id = i, text = "c" .. i } end
		local list = W().ChoiceList(parent(), { rows = 4 })
		list:SetChoices(choices); eq(list:Count(), 10)
		list:Scroll(100); eq(list.rows[4].label:GetText(), "c10")
		list:Scroll(-100); eq(list.rows[1].label:GetText(), "c1")
	end)

	it("an edit box shows its placeholder while empty and reports the edits", function()
		local got
		local e = W().EditBox(parent(), { placeholder = "Search", onChange = function(t) got = t end })
		truthy(e.placeholder:IsShown())
		e:SetText("mob"); eq(got, "mob"); falsy(e.placeholder:IsShown())
		e:SetFocus(); tinted(e.ring, "accent")
		e:ClearFocus(); tinted(e.ring, "outline")
		e:Clear(); truthy(e.placeholder:IsShown())
	end)

	it("a thin bar keeps its fraction between 0 and 1", function()
		local bar = W().ThinBar(parent(), { width = 100 })
		eq(bar:GetFraction(), 0); falsy(bar.fill:IsShown())
		bar:SetFraction(0.5); eq(bar.fill:GetWidth(), 50)
		bar:SetFraction(7); eq(bar:GetFraction(), 1)
		bar:SetFraction("x"); eq(bar:GetFraction(), 0)
	end)

	it("a row hover keeps the row's own scripts", function()
		local n = 0
		local row = CreateFrame("Button")
		row:SetScript("OnEnter", function() n = n + 1 end)
		W().RowHover(row)
		Mock.RunScript(row, "OnEnter"); eq(n, 1); near(Mock.Fill(row.hover)[4], 1, 1e-9)
		Mock.RunScript(row, "OnLeave"); near(Mock.Fill(row.hover)[4], 0, 1e-9)
	end)
end)

describe("tooltip", function()
	local function Tip() return W().Tooltip end
	local function offset(region)
		local _, _, _, x, y = region:GetPoint(1)
		return x, -y
	end

	it("is the addon's own frame, a panel of the theme, and shows the lines of the caller", function()
		local owner = parent()
		local f = Tip().Show(owner, { "Title", "Line", { text = "ok", token = "ok" } })
		eq(f:GetName(), "AzerothThreatwardenTooltip"); eq(f:GetFrameStrata(), "TOOLTIP")
		deepEq(Tip().Lines(), { "Title", "Line", "ok" })
		tinted(f.parts.fill, "surface-3"); tinted(f.parts.ring, "border"); notNil(f.parts.shadow)
		eq(f.parts.fill._asset, "rr_fill_8"); eq(f.parts.ring._asset, "rr_ring_8")
		for i = 1, 3 do inked(f.lines[i], "text-1") end
		Tip().Hide(); falsy(Tip().IsShown())
		isNil(Tip().Show(owner, nil)); isNil(Tip().Show(owner, {}))
	end)

	it("the title is the first of several lines, medium; one line alone, or title = false, has none", function()
		local owner = parent()
		local f = Tip().Show(owner, { "Title", "Line" })
		eq(f.lines[1]:GetFontObject(), Th().Font("BodyMedium")); eq(f.lines[2]:GetFontObject(), Th().Font("Body"))
		for _, content in ipairs({ "alone", { "alone" }, { "one", "two", title = false } }) do
			Tip().Show(owner, content)
			eq(f.lines[1]:GetFontObject(), Th().Font("Body"))
		end
		-- a token never colours the title nor gives it an icon
		Tip().Show(owner, { "Title", "Line", tokens = { [1] = "err" } })
		inked(f.lines[1], "text-1"); isNil(f.marks[1])
		-- a note alone is all the tooltip says: not secondary
		Tip().Show(owner, { "Note", tokens = { "text-2" } })
		inked(f.lines[1], "text-1")
	end)

	it("has 12 points of padding, 6 under the title, 4 between the lines, and at most 280 of width", function()
		local f = Tip().Show(parent(), { "Title", "Line", "Another" })
		local high = f.lines[1]:GetStringHeight()
		local x, y = offset(f.lines[1]); eq(x, 12); eq(y, 12)
		x, y = offset(f.lines[2]); eq(x, 12); eq(y, 12 + high + 6)
		x, y = offset(f.lines[3]); eq(x, 12); eq(y, 12 + high + 6 + high + 4)
		eq(f:GetHeight(), 12 + 3 * high + 6 + 4 + 12)
		eq(f:GetWidth(), 24 + math.max(24, f.lines[3]:GetStringWidth()))
		f = Tip().Show(parent(), ("wide "):rep(100))
		eq(f:GetWidth(), 280 + 24)
	end)

	it("a line of a kind has the kind's icon in its colour at the left and its text in text-1", function()
		local kinds = { ok = "state-safe", warn = "state-warning", err = "state-danger" }
		for kind, name in pairs(kinds) do
			local f = Tip().Show(parent(), { "Title", "State", "Plain", tokens = { [2] = kind } })
			local m = f.marks[2]
			truthy(m:IsShown(), kind); tinted(m, kind); eq(m:GetWidth(), 14)
			deepEq(Mock.Look(m).texCoord, { A().Assets.IconCoords(name) })
			inked(f.lines[2], "text-1")
			local x, y = offset(m)
			eq(x, 12); eq(select(1, offset(f.lines[2])), 12 + 14 + 6); eq(select(2, offset(f.lines[2])), y)
			eq(select(1, offset(f.lines[3])), 12)
		end
		-- the icon counts in the width, and goes with its line
		local f = Tip().Show(parent(), { ("x"):rep(20), tokens = { "err" } })
		eq(f:GetWidth(), 24 + 20 * 6 + 20)
		truthy(f.marks[1]:IsShown())
		Tip().Show(parent(), { "Title", "Plain" })
		falsy(f.marks[1]:IsShown()); falsy(f.marks[2]:IsShown())
		Tip().Show(parent(), "One")
		falsy(f.marks[2]:IsShown())
	end)

	it("Note, State, Add and Append build a content that stays a list of strings", function()
		local lines = { "Title" }
		Tip().Add(lines, "Data")
		isNil(lines.tokens, "nothing is made for plain data")
		Tip().Note(lines, "Note")
		for _, state in ipairs({ "SAFE", "WARNING", "DANGER", "UNKNOWN" }) do Tip().State(lines, state, state) end
		eq(table.concat(lines, ","), "Title,Data,Note,SAFE,WARNING,DANGER,UNKNOWN")
		deepEq(lines.tokens, { [3] = "text-2", [4] = "ok", [5] = "warn", [6] = "err" })
		local both = Tip().Append({ "Other" }, lines)
		deepEq(both.tokens, { [4] = "text-2", [5] = "ok", [6] = "warn", [7] = "err" })
		local f = Tip().Show(parent(), lines)
		inked(f.lines[2], "text-1"); inked(f.lines[3], "text-2")
		isNil(f.marks[7], "UNKNOWN never looks like one of the three"); inked(f.lines[7], "text-1")
	end)

	it("follows a change of theme and of palette while it is shown", function()
		local f = Tip().Show(parent(), { "Title", "State", "Note", tokens = { [2] = "err", [3] = "text-2" } })
		local function check()
			tinted(f.parts.fill, "surface-3"); tinted(f.parts.ring, "border"); tinted(f.marks[2], "err")
			inked(f.lines[1], "text-1"); inked(f.lines[2], "text-1"); inked(f.lines[3], "text-2")
		end
		for _, id in ipairs({ "aurora", "warden", "nebula" }) do Th().Apply(id); check() end
		for _, palette in ipairs({ "redgreen", "blueyellow", "standard" }) do truthy(Th().SetPalette(palette)); check() end
	end)

	it("goes to a point when the anchor is one, and stays on the screen", function()
		local f = Tip().Show(parent(), "x", { "TOPRIGHT", UIParent, "BOTTOMLEFT", 30, 40 })
		deepEq({ f:GetPoint(1) }, { "TOPRIGHT", UIParent, "BOTTOMLEFT", 30, 40 })
		truthy(f:IsClampedToScreen())
	end)
end)

describe("the icon buttons of the windows", function()
	before_boot(function(M)
		M.features = { monitor = true, recording = true, reports = true, timeline = true, replay = true, analytics = true,
			export = true, multitarget = true }
	end)

	-- the text of a button: its own FontStrings, not those of the frames inside it
	local function written(button)
		if (button:GetText() or "") ~= "" then return true end
		for _, r in ipairs({ button:GetRegions() }) do
			if r:GetObjectType() == "FontString" and (r:GetText() or "") ~= "" then return true end
		end
		return false
	end

	it("say what they do in the addon's tooltip", function()
		local ns = Mock.ns
		A().Window:Open(); A().ReportsWindow.Open()
		ns.SettingsWindow.Open("settings")
		truthy(ns.ReplayWindow.Open("none"))   -- no such recording: the window and its controls are there all the same
		local tip, seen = W().Tooltip, 0
		local function check(button, where)
			falsy(written(button), where .. ": it has a text")
			tip.Hide()
			Mock.RunScript(button, "OnEnter")
			eq(tip.Owner(), button, where); truthy(#tip.Lines() > 0 and tip.Lines()[1] ~= "", where)
			tinted(tip.Frame().parts.fill, "surface-3")
			Mock.RunScript(button, "OnLeave")
			falsy(tip.IsShown(), where)
			seen = seen + 1
		end
		for _, name in ipairs({ "close", "lock", "gear" }) do
			check(A().Window.frame.titles.compact[name], "monitor " .. name)
			check(ns.ReportsWindow.frame.title[name], "reports " .. name)
		end
		local settings, replay = ns.SettingsWindow.frame, ns.ReplayWindow.frame
		check(settings.title.close, "settings close"); check(settings.title.lock, "settings lock")
		check(replay.bar.close, "replay close"); check(replay.grip, "replay grip")
		check(replay.zoomIcon, "zoom"); check(replay.wholeIcon, "whole")
		for id, b in pairs(replay.buttons) do check(b, "replay " .. id) end
		truthy(seen >= 18, seen)
	end)
end)

describe("state badge", function()
	local STATES = { safe = "SAFE", warning = "WARNING", danger = "DANGER", unknown = "UNKNOWN" }

	it("shows the icon and the word of every state, in on-state on the state's fill (ST-02)", function()
		for state, word in pairs(STATES) do
			local b = W().StateBadge(parent(), { state = state })
			eq(b:GetState(), state); eq(b.label:GetText(), word)
			tinted(b.fill, "state-" .. state); tinted(b.icon, "on-state"); inked(b.label, "on-state")
			deepEq(Mock.Look(b.icon).texCoord, { A().Assets.IconCoords("state-" .. state) })
			truthy(b.icon:IsShown())
			truthy(b:GetWidth() >= #word * 6 + 25)
		end
	end)

	it("is 14 pt in a row and 18 pt in the header; anything unknown is UNKNOWN", function()
		eq(W().StateBadge(parent()):GetHeight(), 14)
		eq(W().StateBadge(parent(), { large = true }):GetHeight(), 18)
		local b = W().StateBadge(parent(), { state = "panic" })
		eq(b:GetState(), "unknown"); eq(b.label:GetText(), "UNKNOWN")
		b:SetState("danger"); eq(b.label:GetText(), "DANGER")
		b:SetState(nil); eq(b:GetState(), "unknown")
	end)

	it("keeps its colours when the theme changes", function()
		local b = W().StateBadge(parent(), { state = "warning" })
		local before = { b.fill:GetVertexColor() }
		Th().Apply("aurora")
		deepEq({ b.fill:GetVertexColor() }, before)
	end)

	it("speaks Italian on an Italian client", function()
		boot(function(M) M.player.locale = "itIT" end)
		eq(W().StateBadge(parent(), { state = "danger" }).label:GetText(), "PERICOLO")
		eq(W().StateBadge(parent()).label:GetText(), "SCONOSCIUTO")
	end)

	-- The pill is Widgets.PillShape: capL, strip, capR on the frame's own width (no 9-slice, whose corners the client cuts).
	-- Their edges are the frame's two edges and each other's, so there is no gap and no overlap at any width.
	local function meets(b, note)
		local pill = b.fill
		local h = b:GetHeight()
		eq(#pill.parts, 3, note)
		eq(pill.capL:GetWidth(), h / 2, note); eq(pill.capR:GetWidth(), h / 2, note)
		eq(pill.capL:GetHeight(), h, note); eq(pill.strip:GetHeight(), h, note); eq(pill.capR:GetHeight(), h, note)
		deepEq({ Mock.Look(pill.capL).texCoord[1], Mock.Look(pill.capL).texCoord[2] }, { 0, 0.5 }, note)
		deepEq({ Mock.Look(pill.capR).texCoord[1], Mock.Look(pill.capR).texCoord[2] }, { 0.5, 1 }, note)
		-- the caps hold the frame's edges, the strip the caps' inner edges
		local p1, r1, rp1, x1 = pill.capL:GetPoint(1)
		truthy(p1 == "LEFT" and r1 == b and rp1 == "LEFT" and x1 == 0, note)
		local p2, r2, rp2, x2 = pill.capR:GetPoint(1)
		truthy(p2 == "RIGHT" and r2 == b and rp2 == "RIGHT" and x2 == 0, note)
		local s1, sr1, srp1, sx1 = pill.strip:GetPoint(1)
		truthy(s1 == "LEFT" and sr1 == pill.capL and srp1 == "RIGHT" and sx1 == 0, note)
		local s2, sr2, srp2, sx2 = pill.strip:GetPoint(2)
		truthy(s2 == "RIGHT" and sr2 == pill.capR and srp2 == "LEFT" and sx2 == 0, note)
		eq(pill.strip:GetNumPoints(), 2, note)
		-- the width of the frame leaves the strip w - h: never negative
		truthy(b:GetWidth() >= h, note)
		falsy(pill.capL._asset, "not a 9-slice")
	end

	it("is a fully round pill at every height, in every state, at any width", function()
		for _, opts in ipairs({ {}, { large = true }, { small = true } }) do
			for _, state in ipairs({ "safe", "warning", "danger", "unknown" }) do
				opts.state = state
				local b = W().StateBadge(parent(), opts)
				meets(b, state .. " " .. b:GetHeight())
				tintedAll(b.fill, "state-" .. state)
				-- a width that is not whole (the client's texts are), narrow, wide, and exactly a circle
				for _, width in ipairs({ 23.37, 2 * b:GetHeight(), b:GetHeight(), 91.5 }) do
					b:SetWidth(width)
					meets(b, state .. " at " .. width)
					eq(b.fill.capL:GetWidth() + b.fill.capR:GetWidth() + (width - b:GetHeight()), width, "caps + strip")
				end
			end
		end
	end)

	it("keeps its sizes everywhere: 14 in a row, 18 in the header, 12 and an 8 pt icon small; the same widths as before", function()
		local row, large, small = W().StateBadge(parent(), { state = "danger" }), W().StateBadge(parent(), { large = true,
			state = "danger" }), W().StateBadge(parent(), { small = true, state = "danger" })
		eq(row:GetHeight(), 14); eq(large:GetHeight(), 18); eq(small:GetHeight(), 12)
		eq(row.icon:GetWidth(), 10); eq(large.icon:GetWidth(), 10); eq(small.icon:GetWidth(), 8)
		-- the width: the word, plus the icon and its paddings (5 + icon + 3 + 7), at least twice the height
		eq(row.pad, 25); eq(large.pad, 25); eq(small.pad, 23)
		local word = row.label:GetStringWidth()
		eq(row:GetWidth(), math.max(28, word + 25)); eq(large:GetWidth(), math.max(36, word + 25))
		eq(small:GetWidth(), math.max(24, word + 23))
		-- a pill of the plates' width: the pill follows the frame
		small:SetWidth(55.25)
		meets(small, "resized")
	end)

	it("makes its pill when a caller first sets a state, and never for a badge that only measures", function()
		local lazy = W().StateBadge(parent())
		isNil(lazy.fill)                                  -- nothing drawn yet: a badge in a window nobody opened
		isNil(lazy:GetState()); eq(lazy.label:GetText(), "UNKNOWN")   -- no state yet: the lists set one, "unknown" too
		lazy:SetState("unknown")
		notNil(lazy.fill); tintedAll(lazy.fill, "state-unknown"); eq(lazy:GetState(), "unknown")
		local made = lazy.fill
		-- the rows of the lists set a state only when it differs from the badge's: a first "unknown" must draw the pill
		local row = W().StateBadge(parent())
		if row:GetState() ~= "unknown" then row:SetState("unknown") end
		notNil(row.fill); tintedAll(row.fill, "state-unknown")
		lazy:SetState("danger"); truthy(lazy.fill == made); tintedAll(lazy.fill, "state-danger")
		local bare = W().StateBadge(parent(), { bare = true })
		for _, id in ipairs({ "safe", "warning", "danger" }) do bare:SetState(id) end
		isNil(bare.fill)
		eq(bare:GetWidth(), math.max(28, bare.label:GetStringWidth() + 25), "the width is still the word's")
	end)

	it("follows a change of theme and of palette on all three parts", function()
		local b = W().StateBadge(parent(), { state = "danger" })
		for _, id in ipairs({ "aurora", "nebula" }) do
			Th().Apply(id)
			tintedAll(b.fill, "state-danger")
		end
		for _, palette in ipairs({ "redgreen", "blueyellow", "standard" }) do
			truthy(Th().SetPalette(palette))
			tintedAll(b.fill, "state-danger")
		end
		b:SetState("safe")
		tintedAll(b.fill, "state-safe")
		truthy(Th().SetPalette("redgreen"))
		tintedAll(b.fill, "state-safe")
	end)

	it("muted: the pill keeps its shape, icon and word and loses the state's colour, whatever comes first", function()
		local b = W().StateBadge(parent())
		b:SetMuted(true)                                  -- a row that starts frozen, before its first state
		isNil(b.fill)
		b:SetState("danger")
		meets(b, "muted"); tintedAll(b.fill, "surface-3"); tinted(b.icon, "text-2"); inked(b.label, "text-2")
		eq(b:GetState(), "danger"); eq(b.label:GetText(), "DANGER")
		b:SetState("safe"); tintedAll(b.fill, "surface-3"); eq(b.label:GetText(), "SAFE")
		Th().Apply("aurora"); tintedAll(b.fill, "surface-3")
		b:SetMuted(false)
		tintedAll(b.fill, "state-safe"); tinted(b.icon, "on-state"); inked(b.label, "on-state")
		b:SetMuted(true); tintedAll(b.fill, "surface-3")
	end)

	it("a stripe repeats the colour of the state", function()
		local s = W().StateStripe(parent())
		eq(s:GetWidth(), 3); eq(s:GetState(), "unknown")
		s:SetState("safe")
		near(Mock.Fill(s.fill)[2], (select(2, Th().Color("state-safe"))), 1e-6)
		s:SetState("nonsense"); eq(s:GetState(), "unknown")
	end)
end)

describe("threat bar", function()
	local function bar(opts)
		opts = opts or {}
		opts.width = opts.width or 154   -- a track of 100 pt: 154 - 40 (number) - 14 (icon and gap)
		local b = W().ThreatBar(parent(), opts)
		b.track:SetWidth(100)
		return b
	end

	local function dashes(b, shown)
		for i, d in ipairs(b.dashes) do eq(d:IsShown(), shown, "dash " .. i) end
	end

	it("starts unknown: no fill, a dashed outline and a question mark, never an empty bar", function()
		local b = bar()
		eq(b:GetState(), "unknown"); isNil(b:GetPercent())
		falsy(b.fill:IsShown()); eq(b.number:GetText(), "?"); inked(b.number, "text-2")
		dashes(b, true)
		tinted(b.dashes[1], "state-unknown")
		eq(b.track:GetHeight(), 10)
	end)

	it("fills in the colour of the state, with the number at the right in text-1", function()
		still()
		for _, state in ipairs({ "safe", "warning", "danger" }) do
			local b = bar()
			b:Set(87, state)
			truthy(b.fill:IsShown()); near(b.fill:GetWidth(), 87, 1e-9)
			tinted(b.fill, "state-" .. state)
			eq(b.number:GetText(), "87 %"); inked(b.number, "text-1")
			dashes(b, false)
		end
	end)

	it("past 100 % the track is full and a mark says so", function()
		still()
		local b = bar()
		b:Set(100, "danger"); falsy(b.over:IsShown())
		b:Set(132.4, "danger")
		near(b.fill:GetWidth(), 100, 1e-9); truthy(b.over:IsShown()); eq(b.number:GetText(), "132 %")
		eq(b.over:GetWidth(), 2)
	end)

	it("an estimated value has a tilde in text-2; a predicted one shows the predict icon", function()
		still()
		local b = bar()
		b:Set(55, "safe", true)
		eq(b.number:GetText(), "~55 %"); inked(b.number, "text-2"); falsy(b.predict:IsShown())
		b:Set(55, "safe", false, true)
		eq(b.number:GetText(), "55 %"); truthy(b.predict:IsShown())
		deepEq(Mock.Look(b.predict).texCoord, { A().Assets.IconCoords("predict") })
	end)

	it("a value that is not a number, or a state that is unknown or invalid, is drawn as unknown", function()
		still()
		local b = bar()
		for _, case in ipairs({ { nil, "safe" }, { 50, "unknown" }, { 50, nil }, { 50, "panic" }, { "50", "safe" },
			{ -1, "safe" }, { 0 / 0, "safe" }, { math.huge, "danger" } }) do
			b:Set(80, "warning")
			b:Set(case[1], case[2], false, true)
			eq(b:GetState(), "unknown", tostring(case[1]) .. " " .. tostring(case[2]))
			falsy(b.fill:IsShown()); eq(b.number:GetText(), "?"); falsy(b.predict:IsShown()); falsy(b.over:IsShown())
			dashes(b, true)
		end
	end)

	it("0 % known is not unknown: the number says it and there is no dashed outline", function()
		still()
		local b = bar()
		b:Set(0, "safe")
		eq(b.number:GetText(), "0 %"); falsy(b.fill:IsShown()); dashes(b, false)
	end)

	it("draws the ticks at the thresholds", function()
		local b = bar({ thresholds = { 80, 95 } })
		truthy(b.ticks[1]:IsShown()); truthy(b.ticks[2]:IsShown())
		b:SetThresholds(80, 95)
		local _, _, _, x1 = b.ticks[1]:GetPoint(1)
		local _, _, _, x2 = b.ticks[2]:GetPoint(1)
		near(x1, 80, 1e-9); near(x2, 95, 1e-9)
		b:SetThresholds(nil, 100)
		falsy(b.ticks[1]:IsShown()); falsy(b.ticks[2]:IsShown())
	end)

	it("the width slides in 120 ms and the colour fades; never a blink", function()
		local b = bar()
		b:Set(20, "safe")
		falsy(b.fill:IsShown(), "from unknown the width grows from zero")
		tinted(b.fill, "state-safe")
		Mock.RunScript(b, "OnUpdate", 0.13)
		near(b.fill:GetWidth(), 20, 1e-9)
		still()
		b:Set(20.5, "safe")
		C():Set("account.settings.animations", true)
		b:Set(90, "danger")
		Mock.RunScript(b, "OnUpdate", 0.06)
		local w = b.fill:GetWidth()
		truthy(w > 20.5 and w < 90, "on the way: " .. w)
		local r = b.fill:GetVertexColor()
		local from = Th().Color("state-safe")
		local to = Th().Color("state-danger")
		truthy(r > from and r < to, "the colour is between the two")
		Mock.RunScript(b, "OnUpdate", 0.07)
		near(b.fill:GetWidth(), 90, 1e-9); tinted(b.fill, "state-danger")
		isNil(b:GetScript("OnUpdate"))
	end)

	it("becoming unknown in the middle of a slide leaves nothing of the old value", function()
		local b = bar()
		b:Set(20, "safe"); Mock.RunScript(b, "OnUpdate", 0.2)
		b:Set(90, "danger"); Mock.RunScript(b, "OnUpdate", 0.03)
		b:Set(nil)
		falsy(b.fill:IsShown()); isNil(b:GetScript("OnUpdate"))
	end)

	it("does no work when it is given what it already shows", function()
		still()
		local b = bar()
		b:Set(40, "safe")
		b.number:SetText("untouched")
		b:Set(40, "safe")
		eq(b.number:GetText(), "untouched")
	end)

	it("shows the caller's reason in the tooltip, and follows it while the mouse is over", function()
		still()
		local b = bar()
		b:Set(nil, "unknown", false, false, "Secret value")
		Mock.RunScript(b, "OnEnter")
		deepEq(W().Tooltip.Lines(), { "Secret value" })
		b:Set(nil, "unknown", false, false, "Stale")
		deepEq(W().Tooltip.Lines(), { "Stale" })
		b:Set(10, "safe")
		falsy(W().Tooltip.IsShown())
	end)

	it("keeps the state colours in every theme", function()
		still()
		local b = bar()
		b:Set(87, "warning")
		for _, id in ipairs({ "aurora", "warden", "nebula" }) do
			Th().Apply(id)
			tinted(b.fill, "state-warning")
		end
	end)
end)

describe("the diagnostic box in the look of the addon", function()
	it("is a movable dialog with the kit's buttons and fonts", function()
		Mock.ns.Diagnostics.Show()
		local f = Mock.ns.DiagnosticsBox:Frame()
		eq(f:GetName(), "AzerothThreatwardenDiagnosticsBox")
		isNil(f.veil)
		eq(f.title:GetFontObject(), Th().Font("H1"))
		eq(f.edit:GetFontObject(), Th().Font("MonoSmall"))
		eq(f.close:GetLabel(), "Close"); eq(f.selectAll:GetLabel(), "Select all")
		Th().Apply("warden")
		tinted(f.parts.fill, "surface-1")
	end)
end)
