-- The scale of the plates (M18, SPEC-10 §10, §7.1): `plates.scale`, 50-200 % in steps of 5 %, is the SetScale of our own
-- frame, and everything the module draws on a plate lives under that frame, so that the bars, the badge and the disc, the
-- texts, the cast bar, the raid marker, the call icon, the short advice and the mark of the nearest aggro risk follow
-- it together. The lines of one point keep one physical pixel at 50 % (Parts.Rescale). The game's own plate and its
-- clickable area are not touched. The choice and its limits are test_config.lua's, the card test_settings.lua's.

local ITEMS = { { 8149, 5 }, { 17626, 10 }, { 4559, 15 }, { 10645, 20 }, { 13289, 25 }, { 835, 30 }, { 18904, 35 },
	{ 4945, 40 }, { 221316, 45 } }
local SCALES = { 0.5, 1, 2 }

local function config() return Mock.ns.Config end
local function frameOf(token) return Mock.ns.PlateFrames.ForUnit(token) end
local function scale(value) truthy(config():Set("account.settings.plates.scale", value), tostring(value)) end

-- Every frame and region under `root`, in a list.
local function everything(root, out)
	out = out or {}
	for _, region in ipairs({ root:GetRegions() }) do out[#out + 1] = region end
	for _, child in ipairs({ root:GetChildren() }) do
		out[#out + 1] = child
		everything(child, out)
	end
	return out
end

local function under(root, node)
	local at = node
	while at do
		if at == root then return true end
		at = at:GetParent()
	end
	return false
end

-- What a plate must satisfy at any scale: all of it under our frame and anchored only to parts of it, the frame itself at
-- the scale, and nothing taking the mouse (the game's plate takes the clicks).
local function audit(f, plate, wanted, label)
	near(f:GetScale(), wanted, 1e-9)
	truthy(f:GetParent() == plate, label .. ": our frame is a child of the game's plate frame")
	falsy(f:IsMouseEnabled(), label .. ": no mouse")
	local list = everything(f)
	truthy(#list > 20, label .. ": the parts were built (" .. #list .. ")")
	for _, node in ipairs(list) do
		truthy(under(f, node), label .. ": " .. tostring(node:GetObjectType()) .. " is under our frame")
		for i = 1, node:GetNumPoints() do
			local _, relative = node:GetPoint(i)
			truthy(relative == nil or relative == f or under(f, relative),
				label .. ": " .. tostring(node:GetObjectType()) .. " is anchored inside our frame")
		end
		if node.IsObjectType and node:IsObjectType("Frame") then falsy(node:IsMouseEnabled(), label .. ": no mouse") end
		-- no scale of its own below our frame: the one scale is the frame's
		local own = node.GetScale and node:GetScale() or 1
		eq(own, 1, label .. ": " .. tostring(node:GetObjectType()) .. " has no scale of its own")
	end
end

-- The physical pixels a length of our frame covers.
local function pixels(f, length) return length * f:GetScale() * (1080 / 768) end   -- the mock's screen is 1920 x 1080

-- The lines of one point of the design, as the module draws them: each at least one pixel at any scale.
local function hairlines(f, label)
	local p = f.parts
	local at = f:GetScale()
	local want = 1 - 1e-9
	local bar = { p.bar:GetPoint(1) }
	truthy(pixels(f, bar[4]) >= want, label .. ": the fill's inset (" .. pixels(f, bar[4]) .. " px)")
	truthy(pixels(f, p.contour[1]:GetHeight()) >= want, label .. ": a dash")
	truthy(pixels(f, p.contour[2]:GetHeight()) >= want, label .. ": a dash")
	for i = 3, #p.contour do truthy(pixels(f, p.contour[i]:GetWidth()) >= want, label .. ": a tick") end
	truthy(pixels(f, p.target:GetHeight()) >= want, label .. ": the target's line")
	local gap = select(5, p.target:GetPoint(1))
	truthy(pixels(f, -gap) >= want, label .. ": the target's gap")
	truthy(pixels(f, (p.ring:GetWidth() - p.disc:GetWidth()) / 2) >= want, label .. ": the ring of the disc")
	return at
end

local function setup(M)
	M.features = { plates = true, proximity = true, rangebands = true, vigilwarden = true, accessibility = true }
	for _, row in ipairs(ITEMS) do M.ranges.Item(row[1], row[2]) end
	M.instance.Set({ type = "party" })
end

-- The threat on the plates: the badge, the text at the right and the call icon.
local function threatSetup(M)
	M.features = { plates = true, platethreat = true, callicons = true, monitor = true, multitarget = true,
		accessibility = true, coach = false, alerts = false, recording = false, zeroclutter = false }
end

describe("the scale of a plate (SPEC-10 §10)", function()
	before_boot(setup)

	local function mob(n, distance)
		Mock.units.Add("m" .. n, { hostile = true, distance = distance, name = "Grim " .. n, reaction = 2 })
		return Mock.plates.Show("nameplate" .. n, "m" .. n)
	end

	local function nearOn()
		truthy(config():Set("account.settings.vigil.proximity.offset", -2))
		truthy(config():Set("account.settings.vigil.proximity.enabled", true))
		truthy(config():Set("account.settings.plates.vigilMark", true))
		Mock.Advance(1)
	end

	it("starts at 100 %: the frame is at scale 1 and the parts follow", function()
		local plate = mob(1, 17)
		nearOn()
		audit(frameOf("nameplate1"), plate, 1, "100 %")
		eq(#Mock.errors, 0)
	end)

	it("carries the bars, disc, texts, cast bar, marker and the mark of the risk together at 50, 100 and 200 %", function()
		local plate = mob(1, 17)
		nearOn()
		local f = frameOf("nameplate1")
		truthy(f.nearMark and f.nearMark.shown, "the mark of the risk is drawn")
		for _, value in ipairs(SCALES) do
			scale(value)
			local label = ("%d %%"):format(value * 100)
			audit(f, plate, value, label)
			hairlines(f, label)
			-- the sizes of the design stay the design's: the scale is the frame's, not the parts'
			eq(f:GetWidth(), 120)
			eq(f:GetHeight(), 10)
			eq(f.nearMark.holder:GetWidth(), 16)
			eq(f.parts.ring:GetWidth(), 18)
		end
		eq(#Mock.errors, 0)
	end)

	it("carries the badge, the call icon and the text at the right together at 50, 100 and 200 %", function()
		boot(threatSetup)
		local p = Fight.new{
			player = { class = "MAGE", role = "DAMAGER", ranged = true },
			party = { { key = "tank", class = "WARRIOR", role = "TANK", name = "Bram" } },
			mobs = { { key = "boss", tokens = { "target" }, name = "Gorrak" }, { key = "a", name = "Loose imp" } },
		}
		p:start()
		for _, key in ipairs({ "boss", "a" }) do
			p:threat(key, "tank", 1000):threat(key, "player", { raw = 300, scaled = 30 })
		end
		local plates = { Mock.plates.Show("nameplate1", "boss"), Mock.plates.Show("nameplate2", "a") }
		Mock.Advance(1)
		p:aggro("a", "player")
		Mock.Advance(1)
		local f = frameOf("nameplate2")
		truthy(f.threat and f.threat.shown, "the threat badge is drawn")
		truthy(f.call, "the call icon is made")
		for _, value in ipairs(SCALES) do
			scale(value)
			local label = ("%d %%"):format(value * 100)
			audit(f, plates[2], value, label)
			hairlines(f, label)
			audit(frameOf("nameplate1"), plates[1], value, label .. " (the other plate)")
		end
		eq(#Mock.errors, 0)
	end)

	it("changes at once, in combat too, and touches nothing of the game's plate", function()
		local plate = mob(1, 17)
		Mock.combat.Enter()
		local f = frameOf("nameplate1")
		Mock.plates.ClearLog()
		scale(2)
		near(f:GetScale(), 2, 1e-9)
		scale(0.5)
		near(f:GetScale(), 0.5, 1e-9)
		eq(#Mock.plates.log, 0, table.concat(Mock.plates.log, "; "))
		-- the game's plate and its clickable area keep their size: the drawn plate may be bigger than they are
		near(plate:GetScale(), 1, 1e-9)
		eq(plate:GetWidth(), Mock.plates.FrameOf("nameplate1"):GetWidth())
		Mock.combat.Leave()
		eq(#Mock.errors, 0)
	end)

	it("follows Reset settings, and is kept through /reload", function()
		mob(1, 17)
		local f = frameOf("nameplate1")
		scale(1.5)
		near(f:GetScale(), 1.5, 1e-9)
		truthy(config():ResetSettings())
		near(f:GetScale(), 1, 1e-9)
		scale(0.75)
		Mock.Reload()
		near(config():Get("account.settings.plates.scale"), 0.75, 1e-9)
		eq(#Mock.errors, 0)
	end)

	it("keeps the hairlines of a plate made at 50 % and widens them back at 100 %", function()
		scale(0.5)
		mob(1, 17)
		local f = frameOf("nameplate1")
		truthy(f.parts.hair > 1, "a point is half a pixel: the hairline is two points")
		hairlines(f, "50 %")
		scale(1)
		eq(f.parts.hair, 1)
		scale(2)
		eq(f.parts.hair, 1, "never under a point")
		eq(select(4, f.parts.bar:GetPoint(1)), 1)
	end)
end)
