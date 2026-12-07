-- The call icon on screen (M18.5, SPEC-10 §16.8; CI-05, CI-07, CI-09, CI-10; ADR 0027): on the module's plate (the
-- place with and without an advice line, the colour token and the halo, "words only"), before the mob's name in the
-- Dungeon Focus (the Monitor tab and the mob window) and in the monitor's header. The same icon for the same mob
-- everywhere, gone at once when the tank holds it, nothing on the game's plates, nothing with the switch off or the
-- settings off. The choice itself is test_call_icons.lua's. Invented GUIDs and names (ADR 0013).

local function CI() return Mock.ns.CallIcons end
local function V() return Mock.ns.ThreatList.view end
local function F() return V().focus end
local function L() return Mock.ns.L end
local function Th() return Mock.ns.Theme end
local function Assets() return Mock.ns.Assets end
local function Tip() return Mock.ns.Widgets.Tooltip end
local function frame(token) return Mock.ns.PlateFrames.ForUnit(token) end
local function key(mob) return "mob:" .. Mock.units.Get(mob).guid end

-- The glossary's indexes of the example of §16.5.
local WAVE, LEAF, TOWER = 2, 3, 9

local GUID = {
	a = "Creature-0-4372-0-7-1234-0000A1B2C0",   -- 16645, prefers Wave
	b = "Creature-0-4372-0-7-1235-0000A1B2C5",   -- 22597, prefers Wave: takes Leaf after a
	c = "Creature-0-4372-0-7-1234-0000A1B2C3",   -- 7112, prefers Tower
	boss = "Creature-0-4372-0-7-1234-0000A1B2C4", -- 47615, prefers Snow
}
local NAMES = { boss = "Gorrak", a = "Loose imp", b = "Ash hound", c = "Calm rat" }

local FEATURES = { plates = true, platethreat = true, callicons = true, monitor = true, multitarget = true,
	accessibility = true, coach = false, alerts = false, recording = false, zeroclutter = false }

local function features(extra)
	return function(M)
		local f = {}
		for k, v in pairs(FEATURES) do f[k] = v end
		for k, v in pairs(extra or {}) do f[k] = v end
		M.features = f
	end
end
before_boot(features())

-- The boss (the target, the monitored mob) and three adds on the plates nameplate1-4, all held by the tank.
local function pull()
	local p = Fight.new{
		player = { class = "MAGE", role = "DAMAGER", ranged = true },
		party = {
			{ key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" },
			{ key = "healer", class = "PRIEST", role = "HEALER", name = "Sela" },
		},
		mobs = {
			{ key = "boss", tokens = { "target" }, guid = GUID.boss, name = NAMES.boss },
			{ key = "a", guid = GUID.a, name = NAMES.a },
			{ key = "b", guid = GUID.b, name = NAMES.b },
			{ key = "c", guid = GUID.c, name = NAMES.c },
		},
	}
	p:start()
	for _, mob in ipairs(p.mobs) do p:threat(mob, "tank", 1000):threat(mob, "player", { raw = 300, scaled = 30 }) end
	for i, mob in ipairs({ "boss", "a", "b", "c" }) do Mock.plates.Show("nameplate" .. i, mob) end
	Mock.Advance(1)
	return p
end

-- The player takes each mob from the tank: each is loose.
local function loose(p, ...)
	for _, mob in ipairs({ ... }) do p:aggro(mob, "player") end
	Mock.Advance(1)
end

local function takeBack(p, ...)
	for _, mob in ipairs({ ... }) do p:aggro(mob, "tank") end
	Mock.Advance(1)
end

local function open()
	truthy(Mock.ns.FocusList.SetOpen(true))
	V():Layout(380, 320)
end

local function row(mob, list)
	for _, w in ipairs((list or F()).rows) do
		if w:IsShown() and w.key == key(mob) then return w end
	end
end

local function same(got, want, message)
	for i = 1, 4 do
		truthy(math.abs((got[i] or 1) - (want[i] or 1)) < 1e-6, (message or "") .. " [" .. i .. "]")
	end
end

local function colour(token) local r, g, b, a = Th().Color(token) return { r, g, b, a or 1 } end

-- What a plate shows of its call: the glossary index of the icon, or the word, or nil.
local function onPlate(token)
	local f = frame(token)
	local c = f and f.call
	if not (c and c.shown and c.holder:IsShown()) then return nil end
	if c.word and c.word.region:IsShown() then return c.word.region:GetText() end
	return c.index
end

-- The same for a mark of the window.
local function inWindow(mark)
	if not (mark and mark:IsShown()) then return nil end
	if mark.word and mark.word:IsShown() then return mark.word:GetText() end
	return mark.index
end

local function bottomOf(token)
	local point, to, toPoint, x, y = frame(token).call.holder:GetPoint(1)
	eq(point, "BOTTOM") eq(toPoint, "TOP") eq(x, 0)
	truthy(to == frame(token), "anchored to our frame")
	return y
end

local function setting(name, value)
	local db = Mock.ns.Config.db
	db.account.settings.plates = db.account.settings.plates or {}
	db.account.settings.plates[name] = value
	Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.plates." .. name)
end

local function marks(mode) truthy(Mock.ns.Config:Set("account.settings.marks", mode), mode) end

local function noErrors()
	eq(Mock.ns.Bus.errorCount, 0)
	eq(#Mock.errors, 0)
end

describe("the icon on the plate (SPEC-10 §16.8)", function()
	it("draws each of three loose mobs' icons, in its colour with the halo, and none on the others", function()
		local p = pull()
		isNil(onPlate("nameplate2"))
		loose(p, "a", "b", "c")
		eq(onPlate("nameplate2"), WAVE)
		eq(onPlate("nameplate3"), LEAF)
		eq(onPlate("nameplate4"), TOWER)
		isNil(onPlate("nameplate1"), "the tank holds the boss")
		for token, index in pairs({ nameplate2 = WAVE, nameplate3 = LEAF, nameplate4 = TOWER }) do
			local icon = frame(token).call.icon
			local id = CI().ORDER[index]
			eq(icon.region:GetTexture(), Assets().textures.call_icons.path)
			eq(icon.region:GetWidth(), 14) eq(icon.region:GetHeight(), 14)
			local l, r, t, b = Assets().CallIconCoords(id)
			same(rawget(icon.region, "_texCoord"), { l, r, t, b }, id)
			same({ icon.region:GetVertexColor() }, colour("call-" .. id), id)
			eq(#icon.copies, 4, "the halo")
			for _, copy in ipairs(icon.copies) do
				truthy(copy:IsShown())
				same({ copy:GetVertexColor() }, colour("bg"), "halo")
				same(rawget(copy, "_texCoord"), { l, r, t, b }, "halo")
			end
		end
		noErrors()
	end)

	it("sits in the advice's place, centred on the bar, takes no mouse and is a child of our frame alone", function()
		local p = pull()
		loose(p, "a")
		eq(bottomOf("nameplate2"), 15)
		local holder = frame("nameplate2").call.holder
		truthy(holder:GetParent() == frame("nameplate2"))
		falsy(holder:IsMouseEnabled())
		-- nothing of it on the game's plate frames
		for i = 1, 4 do
			local plate = Mock.plates.FrameOf("nameplate" .. i)
			for _, child in ipairs({ plate:GetChildren() }) do
				truthy(child == plate.UnitFrame or child == frame("nameplate" .. i), "nothing else under the game's plate")
			end
		end
		noErrors()
	end)

	it("goes at once when the tank takes the mob back, the others staying", function()
		local p = pull()
		loose(p, "a", "b")
		p:aggro("a", "tank")
		Mock.Advance(0.5)
		isNil(onPlate("nameplate2"))
		eq(onPlate("nameplate3"), WAVE, "b gets the Wave it prefers")
		takeBack(p, "b")
		isNil(onPlate("nameplate3"))
		noErrors()
	end)

	it("goes at the end of the fight and with its plate, and comes back with the plate", function()
		local p = pull()
		loose(p, "a")
		Mock.plates.Hide("nameplate2")
		Mock.Advance(0.5)
		Mock.plates.Show("nameplate2", "a")
		Mock.Advance(1)
		eq(onPlate("nameplate2"), WAVE)
		Mock.combat.Leave()
		Mock.Advance(0.5)
		isNil(onPlate("nameplate2"))
		noErrors()
	end)

	it("writes the glossary's word instead of the icon in words only, and comes back", function()
		local p = pull()
		loose(p, "a", "c")
		marks("text")
		eq(onPlate("nameplate2"), L().CALL_ICON_WAVE)
		eq(onPlate("nameplate4"), L().CALL_ICON_TOWER)
		local word = frame("nameplate2").call.word
		same({ word.region:GetTextColor() }, colour("call-wave"), "word")
		truthy(word.region:GetWidth() <= 60)
		falsy(frame("nameplate2").call.icon.region:IsShown())
		for _, copy in ipairs(word.copies) do eq(copy:GetText(), L().CALL_ICON_WAVE) end
		marks("icons")
		eq(onPlate("nameplate2"), WAVE)
		falsy(word.region:IsShown())
		noErrors()
	end)

	it("takes the colour of the colour-blind palette", function()
		local p = pull()
		loose(p, "a")
		truthy(Mock.ns.Config:Set("account.settings.palette", "redgreen"))
		same({ frame("nameplate2").call.icon.region:GetVertexColor() }, colour("call-wave"), "redgreen")
		same(colour("call-wave"), { 120 / 255, 80 / 255, 250 / 255, 1 }, "its own violet there")
		noErrors()
	end)

	it("shows none with `plates.callIcons` off, while the window keeps its own, and back at once", function()
		local p = pull()
		loose(p, "a")
		open()
		setting("callIcons", false)
		isNil(onPlate("nameplate2"))
		eq(inWindow(row("a").call), WAVE)
		setting("callIcons", true)
		eq(onPlate("nameplate2"), WAVE)
		noErrors()
	end)

	it("shows none with Plateswarden off, and the game's plates are untouched", function()
		local p = pull()
		loose(p, "a")
		setting("enabled", false)
		isNil(frame("nameplate2"))
		local built = Mock.ns.PlateCall.stats.built
		Mock.Advance(1)
		eq(Mock.ns.PlateCall.stats.built, built)
		setting("enabled", true)
		Mock.Advance(1)
		eq(onPlate("nameplate2"), WAVE)
		noErrors()
	end)
end)

describe("with the advice line on the plate (SPEC-10 §15.7, §16.8)", function()
	before_boot(features({ coach = true }))

	it("moves above it, and down to its place when the advice is turned off", function()
		local p = pull()
		loose(p, "a")
		local advice = frame("nameplate2").threat and frame("nameplate2").threat.advice
		truthy(advice and advice.shown, "the player holds a loose mob: its plate has an advice")
		eq(bottomOf("nameplate2"), 29)
		setting("advice", false)
		Mock.Advance(1)
		eq(bottomOf("nameplate2"), 15)
		setting("advice", true)
		Mock.Advance(1)
		eq(bottomOf("nameplate2"), 29)
		noErrors()
	end)
end)

describe("in the Dungeon Focus and the monitor's header (SPEC-10 §16.8)", function()
	it("shows the plate's icon before the mob's name, 12 x 12, and the tooltip names it", function()
		local p = pull()
		open()
		local nameAt = select(4, row("a").name:GetPoint(1))
		loose(p, "a", "b", "c")
		for mob, index in pairs({ a = WAVE, b = LEAF, c = TOWER }) do
			local w = row(mob)
			eq(inWindow(w.call), index, mob)
			eq(w.call.icon:GetWidth(), 12) eq(w.call.icon:GetHeight(), 12)
			local l, r, t, b = Assets().CallIconCoords(CI().ORDER[index])
			same(rawget(w.call.icon, "_texCoord"), { l, r, t, b }, mob)
			same({ w.call.icon:GetVertexColor() }, colour("call-" .. CI().ORDER[index]), mob)
			eq(select(4, w.call:GetPoint(1)), nameAt, "at the start of the name's cell")
			eq(select(4, w.name:GetPoint(1)), nameAt + 14, "the name after it")
		end
		isNil(inWindow(row("boss").call))
		eq(onPlate("nameplate2"), inWindow(row("a").call), "the same on both")
		Mock.RunScript(row("a"), "OnEnter")
		contains(table.concat(Tip().Lines(), "\n"),
			"Call icon: " .. L().CALL_ICON_WAVE .. " (" .. L().CAT_CALCULATED .. ")")
		noErrors()
	end)

	it("goes at once when the tank takes the mob back, and the name returns to its place", function()
		local p = pull()
		open()
		local nameAt = select(4, row("a").name:GetPoint(1))
		loose(p, "a")
		p:aggro("a", "tank")
		Mock.Advance(0.5)
		isNil(inWindow(row("a").call))
		eq(select(4, row("a").name:GetPoint(1)), nameAt)
		noErrors()
	end)

	it("follows CALL_ICONS_CHANGED without waiting for the next read of the pull", function()
		local p = pull()
		open()
		loose(p, "a")
		Mock.plates.Hide("nameplate2")   -- the plate gone: its icon given back at once (CI-05)
		isNil(inWindow(row("a") and row("a").call))
		noErrors()
	end)

	it("shows the monitored mob's icon in the header when its plate has one", function()
		local p = pull()
		isNil(inWindow(V().call))
		local x = select(4, V().mob:GetPoint(1))
		loose(p, "boss")
		local index = CI().Of("nameplate1")
		truthy(index)
		eq(inWindow(V().call), index)
		eq(onPlate("nameplate1"), index)
		eq(select(4, V().mob:GetPoint(1)), x + 14)
		Mock.RunScript(V().header, "OnEnter")
		contains(table.concat(Tip().Lines(), "\n"), "Call icon: " .. Mock.ns.Widgets.CallName(index))
		takeBack(p, "boss")
		isNil(inWindow(V().call))
		eq(select(4, V().mob:GetPoint(1)), x)
		noErrors()
	end)

	it("writes the glossary's word instead of the icon in words only", function()
		local p = pull()
		open()
		loose(p, "a", "boss")
		marks("text")
		V():Layout(380, 320)
		local w = row("a")
		eq(inWindow(w.call), Mock.ns.Widgets.CallName(CI().Of("nameplate2")))
		falsy(w.call.icon:IsShown())
		truthy(w.name:IsShown())
		truthy(select(4, w.name:GetPoint(1)) >= select(4, w.call:GetPoint(1)) + w.call:GetWidth(), "after the word")
		eq(inWindow(V().call), Mock.ns.Widgets.CallName(CI().Of("nameplate1")))
		truthy(select(4, V().mob:GetPoint(1)) >= V().call:GetWidth())
		marks("both")
		eq(inWindow(row("a").call), CI().Of("nameplate2"))
		noErrors()
	end)

	it("keeps the word in a narrow window and leaves the name to the tooltip when nothing is left of it", function()
		local p = pull()
		loose(p, "a")
		marks("text")
		truthy(Mock.ns.FocusList.SetOpen(true))
		V():Layout(220, 320)
		local w = row("a")
		eq(inWindow(w.call), Mock.ns.Widgets.CallName(CI().Of("nameplate2")))
		local free = w.nameWidth - w.call.room
		eq(w.name:IsShown(), free >= Mock.ns.FocusList.NAME_LEAST)
		truthy(w.call:GetWidth() <= w.nameWidth, "cut at the name's cell")
		Mock.RunScript(w, "OnEnter")
		contains(table.concat(Tip().Lines(), "\n"), NAMES.a)
		noErrors()
	end)

	it("shows none with `plates.callIconsWindow` off, while the plates keep theirs", function()
		local p = pull()
		open()
		loose(p, "a", "boss")
		setting("callIconsWindow", false)
		isNil(inWindow(row("a").call))
		isNil(inWindow(V().call))
		eq(onPlate("nameplate2"), WAVE)
		setting("callIconsWindow", true)
		eq(inWindow(row("a").call), WAVE)
		truthy(inWindow(V().call))
		noErrors()
	end)

	it("shows the same icon in the mob window", function()
		truthy(Mock.ns.Config:Set("char.ui.mobs.window", true))
		local p = pull()
		Mock.Advance(1)
		truthy(Mock.ns.MobWindow.Open())
		Mock.Advance(1)
		local list = Mock.ns.MobWindow.frame.view.focus
		loose(p, "a")
		eq(inWindow(row("a", list).call), WAVE)
		takeBack(p, "a")
		isNil(inWindow(row("a", list).call))
		noErrors()
	end)
end)

describe("with the `callicons` switch off (CI-09)", function()
	before_boot(features({ callicons = false }))

	it("makes nothing on the plates, in the rows or in the header", function()
		local p = pull()
		open()
		loose(p, "a", "boss")
		eq(Mock.ns.PlateCall.stats.built, 0)
		isNil(frame("nameplate2").call)
		isNil(V().call)
		for _, w in ipairs(F().rows) do isNil(w.call) end
		noErrors()
	end)
end)

describe("in Italian", function()
	before_boot(function(M)
		features()(M)
		M.player.locale = "itIT"
	end)

	it("says the glossary's Italian word on the plate and in the window", function()
		local p = pull()
		open()
		loose(p, "a")
		marks("text")
		V():Layout(380, 320)
		eq(onPlate("nameplate2"), "Onda")
		eq(inWindow(row("a").call), "Onda")
		noErrors()
	end)
end)
