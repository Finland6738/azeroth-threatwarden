-- UI/PlateThreat.lua of the module (SPEC-10 §15.3-§15.5; SPEC-03 §3; M15.3): the player's threat on a plate. The plate
-- and the threat list show the same state, colour, icon and word for the same record; every row of §15.3 with the badge
-- and the text of §15.4; the change per source and only where it is allowed; the prediction mark; the short reason;
-- nothing invented; nothing before the first read, out of combat, off the mob's list or with the switch off.

local function on(M) M.features = { plates = true, platethreat = true, multitarget = false, recording = false } end
before_boot(on)

local function B() return Mock.ns.PlateBadges end
local function PT() return Mock.ns.PlateThreat end
local function Th() return Mock.ns.Theme end
local function L() return Mock.ns.L end
local function V() return Mock.ns.ThreatList.view end
local function Parts() return Mock.ns.PlateParts end

local function frame(token) return Mock.ns.PlateFrames.ForUnit(token or "nameplate1") end
local function parts(token) return frame(token) and frame(token).threat or nil end
local function visible(token)
	local t = parts(token)
	return t ~= nil and t.shown == true and t.badge:IsShown() and t.right:IsShown()
end
-- The text an element shows (nil when it is hidden).
local function text(el)
	if el and el.shown and el.region:IsShown() then return el.region:GetText() end
	return nil
end
local function icon(el) return (el and el.shown and el.region:IsShown()) and el.name or nil end

-- The badge's word, state, and the colour of the fill and the icon's coordinates.
local function badgeLook(badge)
	local coords = rawget(badge.icon, "_texCoord")
	return { state = badge:GetState(), word = badge.label:GetText(), fill = { badge.fill:GetVertexColor() }, icon = coords }
end

-- What the right of the plate shows, as a short list of words.
local function right(token)
	local t = parts(token)
	if not visible(token) then return nil end
	local out = {}
	if icon(t.mark) then out[#out + 1] = "mark" end
	if text(t.markWord) then out[#out + 1] = text(t.markWord) end
	if text(t.number) then out[#out + 1] = text(t.number) end
	if text(t.why) then out[#out + 1] = text(t.why) end
	if icon(t.arrow) then out[#out + 1] = icon(t.arrow) end
	if text(t.arrowWord) then out[#out + 1] = text(t.arrowWord) end
	if text(t.time) then out[#out + 1] = text(t.time) end
	if icon(t.predict) then out[#out + 1] = "predict" end
	if text(t.predictWord) then out[#out + 1] = text(t.predictWord) end
	return table.concat(out, " ")
end

local PARTY = {
	{ key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" },
	{ key = "healer", class = "PRIEST", role = "HEALER", name = "Sela" },
}

local function newPull(def)
	def = def or {}
	return Fight.new{
		player = def.player or { class = "MAGE", role = "DAMAGER", ranged = true },
		party = def.party or PARTY,
		mobs = { { key = "boss", tokens = { "target" }, name = "Gorrak" }, { key = "add", name = "Imp" } },
	}
end

local function show(token, key) return Mock.plates.Show(token or "nameplate1", key or "boss") end

-- A pull in combat with the tank holding both mobs, the player following; the two plates shown.
local function engage(player, def)
	local pull = newPull(def)
	pull:start():threat("boss", "tank", 1000):threat("boss", "player", player or 500)
		:threat("add", "tank", 1000):threat("add", "player", player or 500)
	show("nameplate1", "boss")
	show("nameplate2", "add")
	return pull
end

local function listRow(token)
	for _, w in ipairs(V().widgets) do
		if w:IsShown() and w.data and w.data.record.unitToken == token then return w end
	end
end

-- The plate of the monitored mob and the player's row of the list: the same state, colour, icon and word.
local function sameAsList(note)
	V():Layout(380, 320)
	V():Redraw()
	local w = listRow("player")
	notNil(w, note)
	truthy(visible("nameplate1"), note)
	deepEq(badgeLook(parts("nameplate1").badge), badgeLook(w.badge), note)
	return w
end

describe("the plate and the list, the same record (D55, PT-02)", function()
	it("shows the list's pill at every state and in every palette", function()
		local pull = engage(500)
		Mock.Advance(1)
		sameAsList("safe")
		eq(parts("nameplate1").badge:GetState(), "safe")
		pull:threat("boss", "player", { raw = 1100, scaled = 84 })
		Mock.Advance(4)
		sameAsList("warning")
		eq(parts("nameplate1").badge:GetState(), "warning")
		pull:aggro("boss", "player"):threat("boss", "player", 1500)
		Mock.Advance(1)
		sameAsList("danger")
		eq(parts("nameplate1").badge:GetState(), "danger")
		for _, palette in ipairs({ "redgreen", "blueyellow", "standard" }) do
			truthy(Mock.ns.Config:Set("account.settings.palette", palette), palette)
			sameAsList(palette)
			deepEq({ parts("nameplate1").badge.fill:GetVertexColor() }, { Th().Color("state-danger") }, palette)
		end
		eq(#Mock.errors, 0)
	end)

	it("shows the number the list shows, and the trend cell of the list for the monitored mob", function()
		local pull = engage(300)
		for i = 1, 14 do
			pull:at(i * 0.5):threat("boss", "player", { raw = 300 + i * 40, scaled = 30 + i * 4 })
		end
		local seen = {}
		for i = 1, 14 do
			pull:to(i * 0.5)
			Mock.Advance(0.1)
			local w = sameAsList("step " .. i)
			local t = parts("nameplate1")
			if w.bar.number:IsShown() and w.bar.number:GetText() ~= "?" then
				eq(text(t.number), w.bar.number:GetText(), "step " .. i)
			end
			if w.time:IsShown() then
				eq(text(t.time), w.time:GetText(), "step " .. i)
				eq(icon(t.predict), "predict", "a predicted time carries its mark")
				seen.time = true
			else
				isNil(text(t.time), "step " .. i)
			end
			local listArrow = w.trend:IsShown() and w.trend.name or nil
			eq(icon(t.arrow), listArrow, "step " .. i)
			if listArrow then
				seen.arrow = true
				deepEq({ t.arrow.region:GetVertexColor() }, { w.trend:GetVertexColor() }, "its token")
			end
		end
		truthy(seen.arrow or seen.time, "the scenario showed a change")
		eq(#Mock.errors, 0)
	end)
end)

describe("the badge's place (SPEC-10 §7.1, §15.5)", function()
	it("sits left of the disc, 12 high, as wide as its word, without the mouse", function()
		engage()
		Mock.Advance(1)
		local f = frame("nameplate1")
		local t = parts("nameplate1")
		local point, rel, relPoint, x = t.badge:GetPoint(1)
		eq(point, "RIGHT") truthy(rel == f) eq(relPoint, "LEFT") eq(x, -11)
		eq(t.badge:GetHeight(), 12)
		truthy(t.badge:GetWidth() <= PT().BADGE_MAX)
		falsy(t.badge:IsMouseEnabled())
		falsy(t.right:IsMouseEnabled())
		local rpoint, rrel, rrelPoint, rx = t.right:GetPoint(1)
		eq(rpoint, "LEFT") truthy(rrel == f) eq(rrelPoint, "LEFT") eq(rx, 122)
		eq(t.right:GetWidth(), PT().RIGHT_MAX)
		eq(PT().RIGHT_MAX, B().MARK + B().NUMBER + B().CHANGE + 2 * B().CELL_GAP, "the three cells")
	end)
end)

describe("the badge's pill (SPEC-10 §7.1, ui-style 3.3)", function()
	-- Widgets.StateBadge small: 12 high, an 8 point icon, the word in the badge font (9 points), round ends that follow the width.
	local function round(badge, note)
		local pill = badge.fill
		eq(badge:GetHeight(), 12, note)
		eq(badge.icon:GetWidth(), 8, note); eq(badge.icon:GetHeight(), 8, note)
		eq(pill.capL:GetWidth(), 6, note); eq(pill.capR:GetWidth(), 6, note)
		eq(pill.capL:GetHeight(), 12, note)
		local _, rel, relPoint, x = pill.capL:GetPoint(1)
		truthy(rel == badge and relPoint == "LEFT" and x == 0, note)
		_, rel, relPoint, x = pill.capR:GetPoint(1)
		truthy(rel == badge and relPoint == "RIGHT" and x == 0, note)
		_, rel, relPoint = pill.strip:GetPoint(1); truthy(rel == pill.capL and relPoint == "RIGHT", note)
		_, rel, relPoint = pill.strip:GetPoint(2); truthy(rel == pill.capR and relPoint == "LEFT", note)
		truthy(badge:GetWidth() >= 12 and badge:GetWidth() <= PT().BADGE_MAX, note)
		eq(Mock.ns.Theme.Font("Badge") ~= nil, true)
		eq(badge.label:GetFontObject(), Th().Font("Badge"), "the word keeps the badge font, 9 points")
	end

	it("is 12 high with an 8 point icon and round ends, right edge where it was, in every state", function()
		local pull = engage(500)
		Mock.Advance(1)
		for _, step in ipairs({ "safe", "warning", "danger" }) do
			if step == "warning" then
				pull:threat("boss", "player", { raw = 1100, scaled = 84 })
				Mock.Advance(4)
			elseif step == "danger" then
				pull:aggro("boss", "player"):threat("boss", "player", 1500)
				Mock.Advance(1)
			end
			local badge = parts("nameplate1").badge
			eq(badge:GetState(), step)
			round(badge, step)
			local point, rel, relPoint, x, y = badge:GetPoint(1)
			eq(point, "RIGHT") truthy(rel == frame("nameplate1")) eq(relPoint, "LEFT") eq(x, -11) eq(y, 0)
			eq((badge.icon:GetPoint(1)), "LEFT"); eq(select(4, badge.icon:GetPoint(1)), 4, "the small badge's padding")
			eq(badge:GetWidth(), math.max(24, badge.label:GetStringWidth() + 23), "word + the 23 of the small pill")
		end
		-- a state the plate has no read for: the unknown pill is the same shape
		parts("nameplate1").badge:SetState("unknown")
		round(parts("nameplate1").badge, "unknown")
	end)

	it("keeps caps and strip meeting at a word as wide as the client measures, odd or fractional", function()
		engage(500)
		Mock.Advance(1)
		local badge = parts("nameplate1").badge
		for _, width in ipairs({ 31.37, 40.5, 57, 88.99, 200 }) do   -- 200: a word too long, cut at BADGE_MAX
			badge.label.GetStringWidth = function() return width end
			badge:SetState("unknown"); badge:SetState("safe")
			parts("nameplate1").compact = nil   -- the plate's own call: the width of the pill for this word
			Mock.ns.PlateBadges.Update(frame("nameplate1"))
			round(badge, width)
			eq(badge:GetWidth(), math.min(math.max(24, width + 23), PT().BADGE_MAX), width)
			eq(badge.fill.capL:GetWidth() + (badge:GetWidth() - 12) + badge.fill.capR:GetWidth(), badge:GetWidth(), "caps + strip")
		end
		badge.label.GetStringWidth = nil
	end)

	it("is a perfect circle with plates.compact, the icon centred, whatever the state", function()
		local pull = engage(500)
		local function set(key, value) truthy(Mock.ns.Config:Set("account.settings.plates." .. key, value), key) end
		set("compact", true)
		Mock.Advance(1)
		for _, state in ipairs({ "safe", "danger" }) do
			if state == "danger" then pull:aggro("boss", "player"):threat("boss", "player", 1500) Mock.Advance(1) end
			local badge = parts("nameplate1").badge
			eq(badge:GetState(), state)
			eq(badge:GetWidth(), 12); eq(badge:GetHeight(), 12)
			eq(badge.fill.capL:GetWidth() + badge.fill.capR:GetWidth(), 12, "two halves of the circle, no strip")
			eq(badge.fill.capL:GetHeight(), 12)
			eq(badge.icon:GetWidth(), 8)
			eq((badge.icon:GetPoint(1)), "CENTER")
			falsy(badge.label:IsShown())
			local point, _, relPoint, x = badge:GetPoint(1)
			eq(point, "RIGHT") eq(relPoint, "LEFT") eq(x, -11)
			eq(Parts().SLOTS.badge.compact, 12); eq(Parts().SLOTS.badge.height, 12)
		end
		set("compact", false)
		round(parts("nameplate1").badge, "back to the pill")
	end)

	it("takes the colour of the state in every theme and palette, on the three parts", function()
		engage(500)
		Mock.Advance(1)
		local badge = parts("nameplate1").badge
		local function all(token, note)
			for i, t in ipairs(badge.fill.parts) do
				deepEq({ t:GetVertexColor() }, { Th().Color(token) }, note .. " " .. i)
			end
		end
		all("state-safe", "safe")
		for _, id in ipairs({ "aurora", "nebula" }) do Th().Apply(id); all("state-safe", id) end
		for _, palette in ipairs({ "redgreen", "blueyellow", "standard" }) do
			truthy(Mock.ns.Config:Set("account.settings.palette", palette), palette)
			all("state-safe", palette)
		end
		eq(#Mock.errors, 0)
	end)

	it("leaves the word room: 7 points after it for a round end of 6, 69 points for the word (every language: test_ui_texts)", function()
		engage(500)
		Mock.Advance(1)
		local badge = parts("nameplate1").badge
		eq(badge.pad, 5 + 8 + 3 + 7)
		eq(PT().BADGE_MAX - badge.pad, 69)
		truthy(7 >= badge:GetHeight() / 2, "the word ends before the round end begins")
		eq(badge.label:GetFontObject(), Th().Font("Badge"), "the badge font, 9 points: never smaller")
		eq(Th().fontSpecs.Badge[2], 9)
	end)
end)

describe("when there is nothing (SPEC-10 §15.3, §15.5)", function()
	it("shows nothing before the first read, off the mob's list and out of combat", function()
		local pull = newPull()
		show("nameplate1", "boss")
		eq(visible("nameplate1"), false)
		isNil(parts("nameplate1"), "nothing made out of combat")
		pull:start()
		Mock.Fire("UNIT_FLAGS", "nameplate1")   -- the client says the mob entered combat
		Mock.Advance(1)
		falsy(visible("nameplate1"), "the player is not on the list (MON-05)")
		pull:threat("boss", "tank", 1000):threat("boss", "player", 500)
		Mock.Advance(1)
		truthy(visible("nameplate1"))
		pull:stop()
		falsy(visible("nameplate1"), "everything goes at the end of the combat")
		eq(#Mock.errors, 0)
	end)

	it("shows nothing for an own plate until its read", function()
		engage()
		local plate = show("nameplate3", "add")   -- in combat, before the next tick
		falsy(plate and visible("nameplate3"))
		Mock.Advance(1)
		truthy(visible("nameplate3"))
	end)

	it("takes the threat away from a plate given back, and a reused frame keeps none", function()
		engage()
		Mock.Advance(1)
		local f = frame("nameplate2")
		truthy(f.threat.shown)
		Mock.plates.Hide("nameplate2")
		falsy(f.threat.shown)
		falsy(f.threat.badge:IsShown())
		eq(#Mock.errors, 0)
	end)
end)

describe("the texts of every state (SPEC-10 §15.3, §15.4)", function()
	-- A slot written by hand, drawn on the plate of nameplate1.
	local function draw(slot)
		local s = { state = false, reason = false, holds = false, number = false, numberKind = false, arrow = false,
			low = false, timeIn = false, predict = false }
		for k, v in pairs(slot) do s[k] = v end
		local of = PT().Of
		PT().Of = function(unit) if unit == "nameplate1" then return s end return of(unit) end
		Mock.ns.Bus.Emit("PLATE_THREAT_CHANGED", "nameplate1")
		PT().Of = of
	end

	local function expect(slot, badge, shows)
		draw(slot)
		if badge == nil then
			falsy(visible("nameplate1"), "no badge")
			return
		end
		eq(parts("nameplate1").badge:GetState(), badge, badge)
		eq(parts("nameplate1").badge.label:GetText(), L()[Th().State(badge).labelKey])
		eq(right("nameplate1"), shows, badge .. " " .. (slot.reason or ""))
	end

	local function pct(n, extra)
		local t = { state = "SAFE", number = n, numberKind = "percent" }
		for k, v in pairs(extra or {}) do t[k] = v end
		return t
	end

	it("values: percentages, margins, the holder mark and the change", function()
		engage()
		expect(pct(62, { arrow = "up" }), "safe", "62 % trend-up")
		expect(pct(62, { arrow = "down" }), "safe", "62 % trend-down")
		expect(pct(62, { arrow = "flat" }), "safe", "62 % trend-flat")
		expect({ state = "SAFE", holds = true, number = 38, numberKind = "margin" }, "safe", "mark +38")
		expect({ state = "SAFE", holds = true, reason = "alone" }, "safe", "mark")
		expect(pct(84, { state = "WARNING" }), "warning", "84 %")
		expect(pct(78, { state = "WARNING", reason = "predicted", arrow = "up", predict = true }), "warning",
			"78 % trend-up predict")
		expect(pct(78, { state = "WARNING", reason = "predicted", predict = true }), "warning", "78 % predict")
		expect(pct(82, { state = "WARNING", timeIn = 4, predict = false }), "warning", "82 % ~4 s predict")
		expect(pct(95, { state = "DANGER" }), "danger", "95 %")
		expect(pct(100, { state = "DANGER", reason = "aggro", holds = true }), "danger", "mark 100 %")
		expect(pct(40, { state = "DANGER", reason = "lost-aggro" }), "danger", "40 %")
		expect({ state = "DANGER", reason = "behind", holds = true, number = -4, numberKind = "margin" }, "danger",
			"mark -4")
		expect({ state = "WARNING", holds = true, number = 0, numberKind = "margin", timeIn = 10 }, "warning",
			"mark 0 ~10 s predict")
		eq(#Mock.errors, 0)
	end)

	it("state only: no number and no change, the mark only when holding", function()
		engage()
		expect({ state = "SAFE", reason = "state-only" }, "safe", "")
		expect({ state = "WARNING", reason = "state-only" }, "warning", "")
		expect({ state = "SAFE", reason = "state-only", holds = true }, "safe", "mark")
		expect({ state = "DANGER", reason = "aggro", holds = true }, "danger", "mark")
		expect({ state = "DANGER", reason = "lost-aggro" }, "danger", "")
	end)

	it("unknown: the grey pill, `?` and the short reason alone, in text-3", function()
		engage()
		local words = { secret = "Secret", stale = "Stale", missing = "N/A", error = "Error", ["no-unit"] = "No unit" }
		for reason, word in pairs(words) do
			-- nothing of the slot but the reason is drawn, whatever else it carries
			expect({ state = "UNKNOWN", reason = reason, holds = true, number = 12, numberKind = "percent",
				arrow = "up", predict = true }, "unknown", "? " .. word)
		end
		expect({ state = "UNKNOWN", reason = "something else" }, "unknown", "? N/A")
		expect({ state = "UNKNOWN" }, "unknown", "? N/A")
		eq(parts("nameplate1").why.token, "text-3")
		deepEq({ parts("nameplate1").why.region:GetTextColor() }, { Th().Color("text-3") })
	end)

	it("a low confidence arrow is text-3, any other text-2", function()
		engage()
		draw(pct(50, { arrow = "up", low = true }))
		eq(parts("nameplate1").arrow.token, "text-3")
		draw(pct(50, { arrow = "up" }))
		eq(parts("nameplate1").arrow.token, "text-2")
	end)

	it("nothing: no state", function()
		engage()
		expect(pct(62), "safe", "62 %")
		expect({ state = false }, nil)
		expect({ state = false, number = 62, numberKind = "percent" }, nil)
	end)

	it("writes a text only when what it shows changes, and keeps the contour", function()
		engage()
		draw(pct(62))
		local t = parts("nameplate1")
		local writes = 0
		local set = t.number.region.SetText
		t.number.region.SetText = function(self, v)
			writes = writes + 1
			return set(self, v)
		end
		draw(pct(62))
		draw(pct(62))
		eq(writes, 0)
		draw(pct(63))
		eq(writes, 1)
		eq(#t.number.copies, 4)
		for _, copy in ipairs(t.number.copies) do eq(copy:GetText(), "63 %") truthy(copy:IsShown()) end
		eq(#t.arrow.copies, 4)
	end)
end)

describe("the sources and the change (SPEC-10 §15.4, PT-05)", function()
	it("an own read never has a change, whatever the threat does", function()
		local pull = engage(300)
		for i = 1, 10 do
			pull:at(i * 0.5):threat("add", "player", { raw = 300 + i * 50, scaled = 30 + i * 5 })
		end
		for i = 1, 10 do
			pull:to(i * 0.5)
			local shows = right("nameplate2")
			if shows then
				falsy(shows:find("trend", 1, true), shows)
				falsy(shows:find("~", 1, true), shows)
				falsy(shows:find("predict", 1, true), shows)
			end
		end
	end)

	it("the monitored mob held by the tank shows the margin, as the header of the monitor", function()
		local pull = newPull({ player = { class = "WARRIOR", role = "TANK" }, party = { { key = "rogue", role = "DAMAGER" } } })
		pull:start():threat("boss", "player", 1000):threat("boss", "rogue", 600)
		show("nameplate1", "boss")
		Mock.Advance(1)
		local margin = math.floor(Mock.ns.ThreatModel.RowOf("player").margin + 0.5)
		eq(right("nameplate1"), "mark +" .. margin)
	end)

	it("a lost-aggro monitored mob: the tank's percentage, no mark", function()
		local pull = newPull({ player = { class = "WARRIOR", role = "TANK" }, party = { { key = "rogue", role = "DAMAGER" } } })
		pull:start():threat("boss", "player", 1000):threat("boss", "rogue", 600)
		show("nameplate1", "boss")
		Mock.Advance(1)
		pull:threat("boss", "rogue", 2000):aggro("boss", "rogue")
		Mock.Advance(4)
		eq(parts("nameplate1").badge:GetState(), "danger")
		falsy(right("nameplate1"):find("mark", 1, true))
		truthy(right("nameplate1"):find(" %", 1, true), "the percentage")
	end)

	it("a secret answer is UNKNOWN with its reason", function()
		local pull = newPull()
		pull:outcome("none")
		pull:start():threat("add", "tank", 1000):threat("add", "player", 500)
		show("nameplate2", "add")
		Mock.Advance(1)
		eq(parts("nameplate2").badge:GetState(), "unknown")
		eq(right("nameplate2"), "? Secret")
	end)

	it("state only: the pill alone for a unit following", function()
		local pull = newPull()
		pull:outcome("state")
		pull:start():threat("add", "tank", 1000):threat("add", "player", 500)
		show("nameplate2", "add")
		Mock.Advance(1)
		eq(parts("nameplate2").badge:GetState(), "safe")
		eq(right("nameplate2"), "")
		pull:aggro("add", "player")
		Mock.Advance(1)
		eq(parts("nameplate2").badge:GetState(), "danger")
		eq(right("nameplate2"), "mark")
	end)
end)

local P = "account.settings.plates."
local function set(key, value) truthy(Mock.ns.Config:Set(P .. key, value), key) end

describe("the compact badge (SPEC-10 §15.5, M15.4)", function()
	it("changes every plate at once to the icon alone, and back", function()
		engage()
		Mock.Advance(1)
		local full = parts("nameplate1").badge:GetWidth()
		set("compact", true)
		for _, token in ipairs({ "nameplate1", "nameplate2" }) do
			local badge = parts(token).badge
			eq(badge:GetWidth(), 12, token)
			eq(badge:GetHeight(), 12, token)
			falsy(badge.label:IsShown(), token)
			truthy(badge.icon:IsShown(), token)
			eq((badge.icon:GetPoint(1)), "CENTER", token)
			local point, _, relPoint, x = badge:GetPoint(1)
			eq(point, "RIGHT") eq(relPoint, "LEFT") eq(x, -11)
		end
		set("compact", false)
		local badge = parts("nameplate1").badge
		truthy(badge.label:IsShown())
		eq(badge:GetWidth(), full)
		eq((badge.icon:GetPoint(1)), "LEFT")
		eq(#Mock.errors, 0)
	end)

	it("stays compact when the state changes, with the icon of the new state", function()
		local pull = engage(500)
		set("compact", true)
		Mock.Advance(1)
		local before = badgeLook(parts("nameplate1").badge)
		pull:aggro("boss", "player"):threat("boss", "player", 1500)
		Mock.Advance(1)
		local badge = parts("nameplate1").badge
		eq(badge:GetState(), "danger")
		eq(badge:GetWidth(), 12)
		falsy(badge.label:IsShown())
		local after = badgeLook(badge)
		falsy(after.icon[1] == before.icon[1] and after.icon[3] == before.icon[3], "another icon")
		truthy(right("nameplate1"):find(" %", 1, true), "the texts at the right stay")
	end)
end)

local function fill(token)
	local p = frame(token).parts
	return { p.fill:GetVertexColor() }, { p.icon:GetVertexColor() }
end
local function colour(token) local r, g, b, a = Th().Color(token) return { r, g, b, a } end

describe("the health coloured by threat risk (SPEC-10 §15.6, M15.4)", function()
	local function agree(token, note)
		deepEq((fill(token)), { parts(token).badge.fill:GetVertexColor() }, note)
	end

	it("takes the badge's colour on every plate at once, and gives the reaction's back", function()
		engage()
		Mock.Advance(1)
		deepEq((fill("nameplate1")), colour("plate-hostile"), "off by default")
		set("riskColour", true)
		agree("nameplate1") agree("nameplate2")
		deepEq((fill("nameplate1")), colour("state-safe"))
		set("riskColour", false)
		deepEq((fill("nameplate1")), colour("plate-hostile"))
		deepEq((fill("nameplate2")), colour("plate-hostile"))
		eq(#Mock.errors, 0)
	end)

	it("never disagrees with the pill: every state, every palette, compact or not", function()
		local pull = engage(500)
		set("riskColour", true)
		Mock.Advance(1)
		agree("nameplate1", "safe")
		pull:threat("boss", "player", { raw = 1100, scaled = 84 })
		Mock.Advance(4)
		eq(parts("nameplate1").badge:GetState(), "warning")
		agree("nameplate1", "warning")
		pull:aggro("boss", "player"):threat("boss", "player", 1500)
		Mock.Advance(1)
		eq(parts("nameplate1").badge:GetState(), "danger")
		agree("nameplate1", "danger")
		for _, palette in ipairs({ "redgreen", "blueyellow", "standard" }) do
			truthy(Mock.ns.Config:Set("account.settings.palette", palette), palette)
			agree("nameplate1", palette)
			deepEq((fill("nameplate1")), colour("state-danger"), palette)
		end
		set("compact", true)
		agree("nameplate1", "compact")
		pull:stop()
		falsy(visible("nameplate1"))
		deepEq((fill("nameplate1")), colour("plate-hostile"), "out of combat: the reaction")
		eq(#Mock.errors, 0)
	end)

	it("colours the classification icon as the bar, grey for the unknown", function()
		local pull = newPull()
		pull:outcome("none")
		pull:start():threat("add", "tank", 1000):threat("add", "player", 500)
		show("nameplate2", "add")
		set("riskColour", true)
		Mock.Advance(1)
		eq(parts("nameplate2").badge:GetState(), "unknown")
		deepEq((fill("nameplate2")), colour("state-unknown"))
		local e = Mock.ns.Plates.Entry("nameplate2")
		local class = e.class
		e.class = "star"
		Mock.ns.Bus.Emit("PLATE_CHANGED", "nameplate2", "class")
		local bar, ic = fill("nameplate2")
		deepEq(ic, bar)
		set("riskColour", false)
		bar, ic = fill("nameplate2")
		deepEq(bar, colour("plate-hostile"))
		deepEq(ic, bar)
		e.class = class
	end)

	it("leaves a tapped mob grey", function()
		engage()
		set("riskColour", true)
		Mock.Advance(1)
		local e = Mock.ns.Plates.Entry("nameplate1")
		e.colour = "tapped"
		Mock.ns.Bus.Emit("PLATE_CHANGED", "nameplate1", "colour")
		truthy(visible("nameplate1"))
		deepEq((fill("nameplate1")), colour("plate-tapped"))
	end)

	it("a secret tapped is handed to the game with the badge's colour", function()
		engage()
		set("riskColour", true)
		Mock.Advance(1)
		local CP = Mock.ns.Compat.Plates
		local real, seen = CP.FillTapped, nil
		CP.FillTapped = function(_, _, tapped, other) seen = { tapped = tapped, other = other } end
		Mock.ns.Plates.Entry("nameplate1").colour = "secret-tapped"
		Mock.ns.Bus.Emit("PLATE_CHANGED", "nameplate1", "colour")
		CP.FillTapped = real
		notNil(seen)
		local r, g, b = seen.other.r, seen.other.g, seen.other.b
		local er, eg, eb = Th().Color("state-safe")
		near(r, er, 1e-6) near(g, eg, 1e-6) near(b, eb, 1e-6)
		local tr = seen.tapped.r
		near(tr, (Th().Color("plate-tapped")), 1e-6)
	end)
end)

describe("with words only (SPEC-07 §5.3)", function()
	it("writes *Aggro*, +, - and =, the time without the icon, and never touches the badge", function()
		local pull = newPull({ player = { class = "WARRIOR", role = "TANK" }, party = { { key = "rogue", role = "DAMAGER" } } })
		pull:start():threat("boss", "player", 1000):threat("boss", "rogue", 600)
		show("nameplate1", "boss")
		Mock.Advance(1)
		local before = badgeLook(parts("nameplate1").badge)
		truthy(Mock.ns.Config:Set("account.settings.marks", "text"))
		eq(right("nameplate1"):match("^%S+"), L().MARK_HOLDER)
		deepEq(badgeLook(parts("nameplate1").badge), before, "the badge is the same in every mode (AC-01)")
		truthy(Mock.ns.Config:Set("account.settings.marks", "icons"))
		eq(right("nameplate1"):match("^%S+"), "mark")
		truthy(Mock.ns.Config:Set("account.settings.marks", "both"))
		eq(right("nameplate1"):match("^%S+"), "mark")
		eq(#Mock.errors, 0)
	end)
end)

describe("with the switch off (PT-10)", function()
	before_boot(function(M) M.features = { plates = true, platethreat = false, multitarget = false } end)

	it("makes nothing and shows nothing: the plates of v0.14.0", function()
		engage()
		Mock.Advance(2)
		truthy(Mock.ns.PlateFrames.Active())
		eq(B().stats.built, 0)
		isNil(parts("nameplate1"))
		isNil(parts("nameplate2"))
		eq(#Mock.errors, 0)
	end)
end)
