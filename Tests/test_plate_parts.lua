-- UI/PlateParts.lua (SPEC-10 §2.2, §3, §6, §7, §8; ADR 0024; M14.5): what a Plateswarden plate shows. Every part and
-- its unknown form; the secret health, name, tapped flag and raid marker go to a widget unread (the secret values of the mock fail
-- the test on any other use); the secret level and classification show nothing; the icons of §6 on a disc in the
-- bar's colour; the target's line without UnitIsUnit; the places of M15 not drawn.

local function V() return Mock.ns.PlateFrames end
local function R() return Mock.ns.Plates end
local function Th() return Mock.ns.Theme end
local function Parts() return Mock.ns.PlateParts end
local function A() return Mock.ns.Assets end
local function L() return Mock.ns.L end

local function world(M)
	M.units.Add("orc", { name = "Orc Grunt", hostile = true, level = 21, health = 60, maxHealth = 100 })
	M.units.Add("boar", { name = "Boar", hostile = true, reaction = 4, level = 19 })
	M.units.Add("wolf", { name = "Wolf", hostile = true, level = 20 })
	M.units.Add("long", { name = string.rep("Longname ", 6), hostile = true })
end

local function on(M)
	world(M)
	M.features = { plates = true }
end

local function show(token, key, opts) return Mock.plates.Show(token, key, opts) end
local function frameOf(plate) return V().FrameOf(plate) end
local function partsOf(plate) return frameOf(plate).parts end
local function entity(key) return Mock.units.Get(key) end

local function colourOf(region)
	local r, g, b = region:GetVertexColor()
	return r, g, b
end
local function isColour(region, token, note)
	local r, g, b = colourOf(region)
	local er, eg, eb = Th().Color(token)
	near(r, er, 1e-6, note or token); near(g, eg, 1e-6, note or token); near(b, eb, 1e-6, note or token)
end

local function isInk(fs, token)
	local r, g, b = fs:GetTextColor()
	local er, eg, eb = Th().Color(token)
	near(r, er, 1e-6, token); near(g, eg, 1e-6, token); near(b, eb, 1e-6, token)
end

local function shownContour(p)
	local n = 0
	for _, t in ipairs(p.contour) do if t:IsShown() then n = n + 1 end end
	return n
end

local function haloText(region, copies, text)
	eq(region:GetText(), text)
	eq(#copies, 4)
	for _, copy in ipairs(copies) do eq(copy:GetText(), text, "the halo holds the same text") end
end

local function setting(key, value)
	local db = Mock.ns.Config.db.account.settings
	db.plates = db.plates or {}
	db.plates[key] = value
	Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.plates." .. key)
end

describe("a hostile enemy (SPEC-10 §7.1)", function()
	before_boot(on)

	it("shows the bar filled with the game's values, its name and level, and nothing else", function()
		local plate = show("nameplate1", "orc")
		local p = partsOf(plate)
		eq(p.bar:GetValue(), 60)
		deepEq({ p.bar:GetMinMaxValues() }, { 0, 100 })
		truthy(p.bar:IsShown())
		isColour(p.fill, "plate-hostile")
		eq(p.fill:GetTexture(), Parts().BAR_TEXTURE)
		local r, g, b, a = Mock.Fill(p.back)[1], Mock.Fill(p.back)[2], Mock.Fill(p.back)[3], Mock.Fill(p.back)[4]
		local er, eg, eb, ea = Th().Color("plate-back")
		near(r, er, 1e-6); near(g, eg, 1e-6); near(b, eb, 1e-6); near(a, ea, 1e-6)
		eq(ea, .80)
		haloText(p.name, p.nameHalo, "Orc Grunt")
		eq(p.name:GetFontObject(), Th().Font("PlateName"))
		haloText(p.level, p.levelHalo, "21")
		eq(p.level:GetFontObject(), Th().Font("PlateLevel"))
		truthy(p.level:IsShown())
		falsy(p.hatch:IsShown())
		falsy(p.mark:IsShown())
		falsy(p.marker:IsShown())
		falsy(p.disc:IsShown()); falsy(p.ring:IsShown()); falsy(p.icon:IsShown())
		falsy(p.target:IsShown())
		eq(shownContour(p), 0)
	end)

	it("places the parts as the layout says and takes no mouse (NP-06)", function()
		local p = partsOf(show("nameplate1", "orc"))
		local f = V().ForUnit("nameplate1")
		local point, rel, relPoint = p.name:GetPoint(1)
		deepEq({ point, relPoint }, { "BOTTOM", "TOP" }); truthy(rel == f)
		point, rel, relPoint = p.level:GetPoint(1)
		deepEq({ point, relPoint }, { "LEFT", "RIGHT" }); truthy(rel == p.name)
		point, rel, relPoint = p.marker:GetPoint(1)
		deepEq({ point, relPoint }, { "RIGHT", "LEFT" }); truthy(rel == p.name)
		point, rel, relPoint = p.ring:GetPoint(1)
		deepEq({ point, relPoint }, { "CENTER", "LEFT" }); truthy(rel == f, "across the left edge of the bar")
		eq((p.ring:GetSize()), 18)
		eq((p.icon:GetSize()), 12)
		eq((p.marker:GetSize()), 12)
		eq(p.target:GetHeight(), 2)
		falsy(p.bar:IsMouseEnabled())
		falsy(p.over:IsMouseEnabled())
		truthy(p.over:GetFrameLevel() > p.bar:GetFrameLevel(), "the disc and the texts above the fill")
	end)

	it("cuts a long readable name at 140 and leaves a short one its width", function()
		local long = partsOf(show("nameplate1", "long"))
		eq(long.name:GetWidth(), 140)
		for _, copy in ipairs(long.nameHalo) do eq(copy:GetWidth(), 140) end
		isNil(Mock.GivenWidth(partsOf(show("nameplate2", "orc")).name))
	end)

	it("follows UNIT_HEALTH, UNIT_MAXHEALTH, UNIT_NAME_UPDATE and UNIT_LEVEL", function()
		local p = partsOf(show("nameplate1", "orc"))
		entity("orc").health = 25
		Mock.Fire("UNIT_HEALTH", "nameplate1")
		eq(p.bar:GetValue(), 25)
		entity("orc").maxHealth = 200
		Mock.Fire("UNIT_MAXHEALTH", "nameplate1")
		deepEq({ p.bar:GetMinMaxValues() }, { 0, 200 })
		entity("orc").name = "Orc Chief"
		Mock.Fire("UNIT_NAME_UPDATE", "nameplate1")
		haloText(p.name, p.nameHalo, "Orc Chief")
		entity("orc").level = 22
		Mock.Fire("UNIT_LEVEL", "nameplate1")
		haloText(p.level, p.levelHalo, "22")
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	it("draws nothing at the places of M15 without the threat on the plates", function()
		local plate = show("nameplate1", "orc")
		local p = partsOf(plate)
		notNil(Parts().SLOTS.badge); notNil(Parts().SLOTS.right); notNil(Parts().SLOTS.advice)
		for _, child in ipairs({ frameOf(plate):GetChildren() }) do
			local kind = child:GetObjectType()
			if kind ~= "Texture" and kind ~= "FontString" then
				truthy(child == p.bar or child == p.over or child == p.cast,
					"only the status bar, the layer above it and the cast bar (M14.6): " .. kind)
			end
		end
		local shown = {}
		for _, region in ipairs({ p.over:GetRegions() }) do
			if region:IsShown() then shown[#shown + 1] = region end
		end
		-- name, level and their four halo copies each (the `?` and the optional parts are hidden)
		eq(#shown, 10, "only the name line is drawn above the bar")
		falsy(p.cast, "no cast bar before the first cast (M18.9)")
	end)
end)

describe("the colour (SPEC-10 §2.2, §8)", function()
	before_boot(on)

	it("is red for a hostile, yellow for a neutral and grey for a tapped mob", function()
		isColour(partsOf(show("nameplate1", "orc")).fill, "plate-hostile")
		isColour(partsOf(show("nameplate2", "boar")).fill, "plate-neutral")
		entity("wolf").tapDenied = true
		local p = partsOf(show("nameplate3", "wolf"))
		isColour(p.fill, "plate-tapped")
		eq(shownContour(p), 0)
	end)

	it("is the unknown token with a dashed contour when the reaction is not known", function()
		Mock.plates.Answer("orc", "reaction", "secret")
		local p = partsOf(show("nameplate1", "orc"))
		isColour(p.fill, "plate-unknown")
		eq(shownContour(p), #p.contour)
	end)

	it("follows a change of flags: tapped then free again", function()
		local p = partsOf(show("nameplate1", "orc"))
		entity("orc").tapDenied = true
		Mock.Fire("UNIT_FLAGS", "nameplate1")
		isColour(p.fill, "plate-tapped")
		entity("orc").tapDenied = false
		Mock.Fire("UNIT_FLAGS", "nameplate1")
		isColour(p.fill, "plate-hostile")
	end)

	it("leaves the choice between two colours to the game when tapped is secret (Q70)", function()
		Mock.plates.Strict()
		Mock.plates.Answer("orc", "tapDenied", "secret")
		entity("orc").classification = "elite"
		local p = partsOf(show("nameplate1", "orc"))
		for _, region in ipairs({ p.fill, p.icon }) do
			local handed = Mock.Look(region).vertexFromBoolean
			notNil(handed)
			truthy(issecretvalue(handed[1]), "the secret flag itself, never read")
			local tr, tg, tb = Th().Color("plate-tapped")
			near(handed[2].r, tr, 1e-6); near(handed[2].g, tg, 1e-6); near(handed[2].b, tb, 1e-6)
			local hr = Th().Color("plate-hostile")
			near(handed[3].r, hr, 1e-6)
		end
		truthy((Mock.plates.handed.SetVertexColorFromBoolean or 0) >= 2)
		Mock.Fire("UNIT_FLAGS", "nameplate1")
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	it("gives the game the new reaction colour when it changes under a secret tapped flag", function()
		Mock.plates.Answer("orc", "tapDenied", "secret")
		local p = partsOf(show("nameplate1", "orc"))
		entity("orc").reaction = 4
		Mock.Fire("UNIT_FACTION", "nameplate1")
		near(Mock.Look(p.fill).vertexFromBoolean[3].r, (Th().Color("plate-neutral")), 1e-6)
	end)

	it("follows the palette and keeps the colours in every theme", function()
		local p = partsOf(show("nameplate1", "orc"))
		for _, id in ipairs(Th().ORDER) do
			Th().Apply(id)
			isColour(p.fill, "plate-hostile", id)
		end
		truthy(Th().SetPalette("redgreen"))
		isColour(p.fill, "plate-hostile")
		near((colourOf(p.fill)), 0xD5 / 255, 1e-6)
		truthy(Th().SetPalette("standard"))
		near((colourOf(p.fill)), 0xD8 / 255, 1e-6)
	end)
end)

describe("a secret health, name and tapped flag (NP-04, ADR 0024)", function()
	before_boot(on)

	it("go to the widgets unread and are never measured, compared or printed", function()
		Mock.plates.Strict()
		for _, q in ipairs({ "health", "maxHealth", "name", "tapDenied" }) do Mock.plates.Answer("orc", q, "secret") end
		local p = partsOf(show("nameplate1", "orc"))
		truthy(issecretvalue(p.bar:GetValue()))
		truthy(issecretvalue(p.name:GetText()))
		for _, copy in ipairs(p.nameHalo) do truthy(issecretvalue(copy:GetText())) end
		isNil(Mock.GivenWidth(p.name), "a secret name is not measured")
		truthy(p.bar:IsShown())
		falsy(p.hatch:IsShown(), "a secret health is a known health")
		eq(p.name:GetFontObject(), Th().Font("PlateName"))
		isInk(p.name, "text-1")
		Mock.Fire("UNIT_HEALTH", "nameplate1")
		Mock.Fire("UNIT_NAME_UPDATE", "nameplate1")
		Mock.Fire("UNIT_FLAGS", "nameplate1")
		truthy((Mock.plates.handed.SetText or 0) >= 5)
		eq(Mock.ns.Bus.errorCount, 0)
		falsy(Mock.ns.Diagnostics.Report():find("Orc Grunt", 1, true))
	end)
end)

describe("a health with no answer (SPEC-10 §2.2)", function()
	before_boot(on)

	it("shows no fill, a hatched back and a muted `?`, and comes back with the answer", function()
		Mock.plates.Answer("orc", "health", "error")
		local p = partsOf(show("nameplate1", "orc"))
		falsy(p.bar:IsShown())
		truthy(p.hatch:IsShown())
		truthy(p.mark:IsShown())
		haloText(p.mark, p.markHalo, L().PLATE_UNKNOWN_MARK)
		isInk(p.mark, "text-3")
		isColour(p.hatch, "plate-unknown")
		Mock.plates.Answer("orc", "health", nil)
		Mock.Fire("UNIT_HEALTH", "nameplate1")
		truthy(p.bar:IsShown())
		falsy(p.hatch:IsShown())
		falsy(p.mark:IsShown())
	end)
end)

describe("a client without UnitHealth", function()
	before_boot(function(M) on(M) M.Remove("UnitHealth") end)

	it("shows the unknown form", function()
		local p = partsOf(show("nameplate1", "orc"))
		falsy(p.bar:IsShown())
		truthy(p.hatch:IsShown())
		eq(Mock.ns.Bus.errorCount, 0)
	end)
end)

describe("a name with no answer", function()
	before_boot(on)

	it("shows the word Unknown, muted", function()
		Mock.plates.Answer("orc", "name", "nil")
		local p = partsOf(show("nameplate1", "orc"))
		haloText(p.name, p.nameHalo, L().PLATE_NAME_UNKNOWN)
		isInk(p.name, "text-3")
		Mock.plates.Answer("orc", "name", nil)
		Mock.Fire("UNIT_NAME_UPDATE", "nameplate1")
		haloText(p.name, p.nameHalo, "Orc Grunt")
		isInk(p.name, "text-1")
		Mock.plates.Answer("orc", "name", "error")
		Mock.Fire("UNIT_NAME_UPDATE", "nameplate1")
		haloText(p.name, p.nameHalo, L().PLATE_NAME_UNKNOWN)
	end)
end)

describe("the level (SPEC-10 §2.2)", function()
	before_boot(on)

	it("is `??` for -1 and absent when secret, nil or failing", function()
		entity("orc").level = -1
		local p = partsOf(show("nameplate1", "orc"))
		haloText(p.level, p.levelHalo, "??")
		eq(L().PLATE_LEVEL_SKULL, "??")
		truthy(p.level:IsShown())
		for _, mode in ipairs({ "secret", "nil", "error" }) do
			Mock.plates.Strict()
			Mock.plates.Answer("orc", "level", mode)
			Mock.Fire("UNIT_LEVEL", "nameplate1")
			falsy(p.level:IsShown(), mode)
			for _, copy in ipairs(p.levelHalo) do falsy(copy:IsShown(), mode) end
		end
		Mock.plates.Answer("orc", "level", nil)
		entity("orc").level = 60
		Mock.Fire("UNIT_LEVEL", "nameplate1")
		truthy(p.level:IsShown())
		haloText(p.level, p.levelHalo, "60")
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	it("is not shown with the setting off, at once, and comes back", function()
		local p = partsOf(show("nameplate1", "orc"))
		setting("level", false)
		falsy(p.level:IsShown())
		setting("level", true)
		truthy(p.level:IsShown())
	end)
end)

describe("the classification (SPEC-10 §6, §7.1)", function()
	before_boot(on)

	local function icon(def, instance)
		Mock.units.Add("mob", { name = "Mob", hostile = true, classification = def.c, bossMob = def.boss })
		if instance then R().instanceType = instance end
		return partsOf(show("nameplate5", "mob"))
	end
	local function coords(name) return { A().IconCoords(name) } end

	local function expect(p, name)
		if not name then
			falsy(p.icon:IsShown()); falsy(p.disc:IsShown()); falsy(p.ring:IsShown())
			return
		end
		truthy(p.icon:IsShown()); truthy(p.disc:IsShown()); truthy(p.ring:IsShown())
		deepEq(Mock.Look(p.icon).texCoord, coords(name))
		local r, g, b = p.icon:GetVertexColor()
		local fr, fg, fb = p.fill:GetVertexColor()
		deepEq({ r, g, b }, { fr, fg, fb }, "the icon in the bar's colour")
	end

	it("shows a dragon for a boss in a raid", function() expect(icon({ c = "worldboss" }, "raid"), "dragon") end)
	it("shows a skull for a world boss outside", function() expect(icon({ c = "worldboss" }, "none"), "skull") end)
	it("shows a skull for a dungeon boss", function() expect(icon({ c = "elite", boss = true }, "party"), "skull") end)
	it("shows a star for an elite", function() expect(icon({ c = "elite" }), "star") end)
	it("shows a crown for a rare elite", function() expect(icon({ c = "rareelite" }), "crown") end)
	it("shows an eye for a rare", function() expect(icon({ c = "rare" }), "eye") end)
	it("shows nothing and no disc for a normal mob", function() expect(icon({ c = "normal" }), nil) end)

	it("shows nothing for a secret classification, never a guess", function()
		Mock.units.Add("mob", { name = "Mob", hostile = true, classification = "elite", level = -1 })
		Mock.plates.Answer("mob", "classification", "secret")
		expect(partsOf(show("nameplate5", "mob")), nil)
	end)

	it("follows UNIT_CLASSIFICATION_CHANGED", function()
		local p = icon({ c = "normal" })
		entity("mob").classification = "rare"
		Mock.Fire("UNIT_CLASSIFICATION_CHANGED", "nameplate5")
		expect(p, "eye")
		entity("mob").classification = "normal"
		Mock.Fire("UNIT_CLASSIFICATION_CHANGED", "nameplate5")
		expect(p, nil)
	end)

	it("draws the grey and the unknown colour on the icon too", function()
		Mock.units.Add("mob", { name = "Mob", hostile = true, classification = "elite" })
		entity("mob").tapDenied = true
		local p = partsOf(show("nameplate5", "mob"))
		isColour(p.icon, "plate-tapped")
		expect(p, "star")
	end)
end)

describe("the raid marker (SPEC-10 §7.1)", function()
	before_boot(on)

	it("shows the game's marker of its index, and none when there is none", function()
		entity("orc").marker = 3
		local p = partsOf(show("nameplate1", "orc"))
		truthy(p.marker:IsShown())
		eq(p.marker:GetTexture(), "Interface\\TargetingFrame\\UI-RaidTargetingIcons")
		deepEq(Mock.Look(p.marker).texCoord, { 0.5, 0.75, 0, 0.25 })
		entity("orc").marker = 6
		Mock.Fire("RAID_TARGET_UPDATE")
		deepEq(Mock.Look(p.marker).texCoord, { 0.25, 0.5, 0.25, 0.5 })
		entity("orc").marker = nil
		Mock.Fire("RAID_TARGET_UPDATE")
		falsy(p.marker:IsShown())
		entity("orc").marker = 8
		Mock.Fire("RAID_TARGET_UPDATE")
		truthy(p.marker:IsShown())
		deepEq(Mock.Look(p.marker).texCoord, { 0.75, 1, 0.25, 0.5 })
	end)

	local function cell(index)
		local column, row = (index - 1) % 4, index > 4 and 1 or 0
		return { column / 4, (column + 1) / 4, row / 4, (row + 1) / 4 }
	end
	local function isMark(p, index, note)
		eq(p.marker:IsShown(), index ~= nil, note)
		if index then deepEq(Mock.Look(p.marker).texCoord, cell(index), note) end
	end
	-- Nothing of the plate holds a secret: the parts' own fields (the widgets keep what the game gave them).
	local function holdsNothing(p)
		for key, value in pairs(p) do falsy(issecretvalue(value), tostring(key)) end
	end
	local function line() return table.concat(R().DebugLines(), "\n") end

	it("shows a secret marker as the game gives it, never read: put on, changed, removed, put back", function()
		Mock.plates.Strict()
		Mock.plates.Answer("orc", "marker", "secret")
		local p = partsOf(show("nameplate1", "orc"))
		isMark(p, nil, "no marker yet")
		for _, index in ipairs({ 8, 3, 0, 8 }) do
			entity("orc").marker = index > 0 and index or nil
			Mock.Fire("RAID_TARGET_UPDATE")
			isMark(p, index > 0 and index or nil, "marker " .. index)
			holdsNothing(p)
		end
		eq(Mock.plates.handed.SetSpriteSheetCell, 3)
		eq(Mock.ns.Bus.errorCount, 0)
		eq(#Mock.errors, 0)
	end)

	it("follows a marker that moves to another mob, in combat too", function()
		Mock.plates.Answer("orc", "marker", "secret")
		Mock.plates.Answer("wolf", "marker", "secret")
		local a, b = partsOf(show("nameplate1", "orc")), partsOf(show("nameplate2", "wolf"))
		Mock.combat.Enter()
		entity("orc").marker = 8
		Mock.Fire("RAID_TARGET_UPDATE")
		isMark(a, 8) isMark(b, nil)
		entity("orc").marker, entity("wolf").marker = nil, 8
		Mock.Fire("RAID_TARGET_UPDATE")
		isMark(a, nil) isMark(b, 8)
	end)

	it("is right on a plate of the pool, whatever the mob before it had", function()
		entity("orc").marker = 8
		Mock.plates.Answer("orc", "marker", "secret")
		entity("boar").marker = 2
		local plate = show("nameplate1", "orc")   -- marked before its plate appears: no event comes
		local p = partsOf(plate)
		isMark(p, 8, "secret")
		for _, after in ipairs({ { "boar", 2 }, { "orc", 8 }, { "wolf", nil }, { "orc", 8 }, { "boar", 2 } }) do
			Mock.plates.Hide("nameplate1")
			truthy(show("nameplate1", after[1]) == plate, "the pooled frame")
			isMark(p, after[2], after[1])
			holdsNothing(p)
		end
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	it("is absent when the game fails, refuses the secret or has no such function", function()
		entity("orc").marker = 2
		local p = partsOf(show("nameplate1", "orc"))
		isMark(p, 2)
		Mock.plates.Answer("orc", "marker", "error")
		Mock.Fire("RAID_TARGET_UPDATE")
		isMark(p, nil, "error")
		Mock.plates.Answer("orc", "marker", "secret")
		Mock.Fire("RAID_TARGET_UPDATE")
		isMark(p, 2, "secret")
		p.marker.SetSpriteSheetCell = function() error("refused") end
		Mock.Fire("RAID_TARGET_UPDATE")
		isMark(p, nil, "refused")
		Mock.plates.Answer("orc", "marker", nil)
		local real = GetRaidTargetIndex
		GetRaidTargetIndex = nil
		Mock.Fire("RAID_TARGET_UPDATE")
		isMark(p, nil, "missing")
		contains(line(), "raid markers: on screen 0 · readings: readable 1, secret 1, none 0, failed 3 (missing 1, "
			.. "error 1, refused 1)")
		GetRaidTargetIndex = real
		Mock.Fire("RAID_TARGET_UPDATE")
		isMark(p, 2, "back")
		contains(line(), "raid markers: on screen 1 · readings: readable 2, secret 1, none 0, failed 3")
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	it("stays 12 x 12 before the name, over the plate, also beside a secret or a cut name", function()
		Mock.plates.Answer("orc", "name", "secret")
		for token, key in pairs({ nameplate1 = "orc", nameplate2 = "long" }) do
			entity(key).marker = 8
			local p = partsOf(show(token, key))
			isMark(p, 8, key)
			deepEq({ p.marker:GetSize() }, { 12, 12 })
			local point, to, at, x, y = p.marker:GetPoint(1)
			deepEq({ point, at, x, y }, { "RIGHT", "LEFT", -2, 0 }, key)
			truthy(to == p.name)
			-- above the bars' frames, and above the disc (ARTWORK) on the same frame: a short name brings it near the left edge
			eq(p.marker:GetDrawLayer(), "OVERLAY")
			eq(p.disc:GetDrawLayer(), "ARTWORK")
			truthy(p.marker:GetParent() == p.disc:GetParent())
			truthy(p.marker:GetParent():GetFrameLevel() > p.bar:GetFrameLevel(), key)
			-- and above the cast bar, which the first cast makes (M18.9)
			falsy(p.cast, key)
			Mock.tactics.Cast(token, key, "cast", {})
			for _, under in ipairs({ p.cast, p.castBar, p.spellIcon:GetParent() }) do
				truthy(p.marker:GetParent():GetFrameLevel() > under:GetFrameLevel(), key)
			end
		end
	end)

	it("hears RAID_TARGET_UPDATE as long as the plates are on, and only then", function()
		truthy(R().registered.RAID_TARGET_UPDATE)
		setting("enabled", false)
		falsy(R().registered.RAID_TARGET_UPDATE)
		setting("enabled", true)
		truthy(R().registered.RAID_TARGET_UPDATE)
	end)
end)

describe("the target's line (SPEC-10 §2.2)", function()
	before_boot(on)

	it("is on the target's plate only, without UnitIsUnit, and moves with it", function()
		local a, b = show("nameplate1", "orc"), show("nameplate2", "wolf")
		local calls = 0
		local plain = UnitIsUnit
		UnitIsUnit = function(...) calls = calls + 1 return plain(...) end
		Mock.units.Target("player", "orc")
		truthy(partsOf(a).target:IsShown())
		falsy(partsOf(b).target:IsShown())
		Mock.units.Target("player", "wolf")
		falsy(partsOf(a).target:IsShown())
		truthy(partsOf(b).target:IsShown())
		Mock.units.Target("player", nil)
		falsy(partsOf(b).target:IsShown())
		eq(calls, 0, "no UnitIsUnit")
		UnitIsUnit = plain
	end)

	local function accent(p)
		local r, g, b = Th().Color("accent")
		local t = Mock.Fill(p.target)
		near(t[1], r, 1e-6); near(t[2], g, 1e-6); near(t[3], b, 1e-6)
	end

	it("is in the accent of the theme", function()
		local p = partsOf(show("nameplate1", "orc"))
		for _, id in ipairs(Th().ORDER) do
			Th().Apply(id)
			accent(p)
		end
	end)

	it("is on a plate that appears already targeted, and goes with it", function()
		Mock.units.Target("player", "orc")
		local plate = show("nameplate1", "orc")
		truthy(partsOf(plate).target:IsShown())
		Mock.plates.Hide("nameplate1")
		falsy(partsOf(plate).target:IsShown())
		local again = show("nameplate2", "wolf")
		falsy(partsOf(again).target:IsShown(), "the pooled frame keeps no line")
	end)

	it("is nowhere when the target has no plate of ours", function()
		local p = partsOf(show("nameplate1", "orc"))
		Mock.units.Add("friend", { name = "Friend", hostile = false })
		show("nameplate2", "friend")
		Mock.units.Target("player", "friend")
		falsy(p.target:IsShown())
		falsy(frameOf(Mock.plates.FrameOf("nameplate2")):IsShown())
	end)
end)

describe("a frame reused by the pool (SPEC-10 §4.3)", function()
	before_boot(on)

	it("keeps nothing of the unit before it", function()
		entity("orc").marker = 4
		entity("orc").classification = "elite"
		Mock.units.Target("player", "orc")
		local plate = show("nameplate1", "orc")
		Mock.plates.Hide("nameplate1")
		Mock.units.Target("player", nil)
		eq(show("nameplate2", "boar"), plate, "the same game frame")
		local p = partsOf(plate)
		haloText(p.name, p.nameHalo, "Boar")
		haloText(p.level, p.levelHalo, "19")
		falsy(p.marker:IsShown())
		falsy(p.disc:IsShown())
		falsy(p.target:IsShown())
		isColour(p.fill, "plate-neutral")
		eq(Parts().stats.built, 1, "the regions are made once per frame")
	end)
end)
