-- UI/Plates.lua (SPEC-10 §4.3, §4.4, §5, §11, §12; ADR 0023, 0025; M14.4): the addon's frame on each enemy nameplate
-- and the game's unit frame hidden under it. Every touch of a frame of the game's plates other than those SPEC-10 §13
-- lists fails the test (the log of Tests/mock/57_nameplates.lua); a pooled game frame handed to another plate is hidden
-- again for an enemy and given back for a friend; the guard puts the alpha back and does nothing once the plates are
-- off; turning the plates off gives the game's plates back at once; one second with 40 plates stays within the budget
-- of SPEC-10 §11.

local function V() return Mock.ns.PlateFrames end
local function R() return Mock.ns.Plates end
local function CP() return Mock.ns.Compat.Plates end

-- What SPEC-10 §13 lets the addon do to a frame of the game's plates: rawget of `UnitFrame` (not logged), IsForbidden,
-- IsProtected, SetAlpha, hooksecurefunc(…, "SetAlpha"), HookScript("OnShow") and the creation of our child (no touch).
local ALLOWED = { IsForbidden = true, IsProtected = true, SetAlpha = true, ["hooksecurefunc SetAlpha"] = true,
	HookScript = true, ["HookScript OnShow"] = true }

local function noOtherTouch()
	deepEq(Mock.plates.Touches(ALLOWED), {}, "a touch SPEC-10 does not list")
end

local function world(M)
	M.units.Add("orc", { name = "Orc Grunt", hostile = true })
	M.units.Add("boar", { name = "Boar", hostile = true, reaction = 4 })
	M.units.Add("wolf", { name = "Wolf", hostile = true })
	M.units.Add("guard", { name = "Guard", isPlayer = false })
	M.units.Add("rogue", { name = "Rogue", hostile = true })
	M.units.Get("rogue").isPlayer = true
end

local function on(M)
	world(M)
	M.features = { plates = true }
end

local function show(token, key, opts) return Mock.plates.Show(token, key, opts) end
local function unitFrameOf(plate) return rawget(plate, "UnitFrame") end
local function alphaOf(frame) return rawget(frame, "_alpha") end
local function setting(key, value)
	local db = Mock.ns.Config.db.account.settings
	db.plates = db.plates or {}
	db.plates[key] = value
	Mock.ns.Bus.Emit("CONFIG_CHANGED", "account.settings.plates." .. key)
end

describe("with the switch off (NP-09)", function()
	before_boot(world)

	it("makes no frame, registers no display event and touches no frame of the game", function()
		show("nameplate1", "orc")
		show("nameplate2", "guard")
		falsy(V().Active())
		falsy(V().enabled)
		eq(V().stats.made, 0)
		isNil(V().FrameOf(Mock.plates.FrameOf("nameplate1")))
		for _, event in ipairs(R().DISPLAY_EVENTS) do falsy(R().registered[event], event) end
		eq(alphaOf(unitFrameOf(Mock.plates.FrameOf("nameplate1"))), 1)
		deepEq(Mock.plates.Touches(), {}, "no touch at all")
		eq(Mock.Listeners("ADDON_ACTION_BLOCKED"), 0)
	end)
end)

describe("the frame of a plate (SPEC-10 §4.3)", function()
	before_boot(on)

	it("is a child of the base plate frame, centred on it, without the mouse, scale and alpha its own", function()
		local plate = show("nameplate1", "orc")
		truthy(V().Active())
		local f = V().FrameOf(plate)
		notNil(f)
		truthy(f:GetParent() == plate, "the base frame, never the UnitFrame")
		falsy(f:GetParent() == unitFrameOf(plate))
		local point, rel, relPoint, x, y = f:GetPoint(1)
		eq(point, "CENTER") truthy(rel == plate) eq(relPoint, "CENTER") eq(x, 0) eq(y, 0)
		eq(f:GetNumPoints(), 1)
		falsy(f:IsMouseEnabled(), "NP-06: the clicks go to the game's plate")
		eq(f:GetScale(), 1)
		eq(f:GetAlpha(), 1)
		eq((f:GetSize()), V().WIDTH)
		truthy(f:IsShown())
		truthy(V().ForUnit("nameplate1") == f)
		eq(alphaOf(unitFrameOf(plate)), 0, "the game's unit frame hidden with its alpha")
		truthy(rawget(unitFrameOf(plate), "_shown"), "never hidden with Hide")
		eq(Mock.ns.Compat.Capability("plates"), "available")
		noOtherTouch()
	end)

	it("hides the game's frame with SetAlpha(0) and the guard's two hooks, once per frame", function()
		local plate = show("nameplate1", "orc")
		local log = table.concat(Mock.plates.log, "\n")
		contains(log, "NamePlate1.UnitFrame: hooksecurefunc SetAlpha")
		contains(log, "NamePlate1.UnitFrame: HookScript OnShow")
		Mock.plates.Hide("nameplate1")
		show("nameplate2", "wolf")
		local hooks = 0
		for _, entry in ipairs(Mock.plates.log) do
			if entry:find("hooksecurefunc", 1, true) then hooks = hooks + 1 end
		end
		eq(hooks, 1, "the same frame is hooked once")
		eq(CP().guardStats.hooked, 1)
		truthy(Mock.plates.FrameOf("nameplate2") == plate)
		noOtherTouch()
	end)

	it("is made at NAME_PLATE_CREATED, one per game frame and never more", function()
		local plates = {}
		for i = 1, 6 do plates[i] = show("nameplate" .. i, i % 2 == 0 and "guard" or "orc") end
		eq(Mock.plates.created, 6)
		eq(V().stats.made, 6, "a frame for the friends' plates too: made with the game's frame")
		for round = 1, 5 do
			for i = 1, 6 do Mock.plates.Hide("nameplate" .. i) end
			for i = 1, 6 do show("nameplate" .. i, (i + round) % 2 == 0 and "guard" or "orc") end
		end
		eq(Mock.plates.created, 6, "the game's pool")
		eq(V().stats.made, 6, "as many frames as the game's")
		for i = 1, 6 do notNil(V().FrameOf(plates[i])) end
		noOtherTouch()
	end)

	it("makes the frame of a plate born before the plates were on when its enemy comes", function()
		setting("enabled", false)
		falsy(V().Active())
		local plate = show("nameplate3", "orc")
		eq(V().stats.made, 0)
		eq(alphaOf(unitFrameOf(plate)), 1)
		setting("enabled", true)
		truthy(V().Active())
		notNil(V().FrameOf(plate), "found by the sweep")
		eq(alphaOf(unitFrameOf(plate)), 0)
		noOtherTouch()
	end)

	it("leaves a friend, a player and the friends' frames untouched (NP-01)", function()
		local guard = show("nameplate1", "guard")
		local rogue = show("nameplate2", "rogue")
		eq(alphaOf(unitFrameOf(guard)), 1)
		eq(alphaOf(unitFrameOf(rogue)), 1)
		falsy(V().FrameOf(guard):IsShown())
		for _, entry in ipairs(Mock.plates.log) do
			falsy(entry:find("UnitFrame", 1, true), "nothing on a friend's unit frame: " .. entry)
		end
	end)

	it("touches nothing of a forbidden plate or of a forbidden unit frame", function()
		show("nameplate1", "orc", { forbidden = true })
		eq(V().stats.made, 0)
		deepEq(Mock.plates.Touches(), {}, "the forbidden events are the game's")
		local plate = show("nameplate2", "wolf")
		Mock.plates.Hide("nameplate2")
		rawset(unitFrameOf(plate), "_forbidden", true)
		Mock.plates.ClearLog()
		show("nameplate2", "orc")
		eq(V().stats.forbidden, 1)
		eq(alphaOf(unitFrameOf(plate)), 1)
		falsy(V().FrameOf(plate):IsShown(), "the plate stays the game's")
		deepEq(Mock.plates.Touches({ IsForbidden = true }), {}, "only asked whether it is forbidden")
	end)
end)

describe("the game's pool (SPEC-10 §4.3, M14.4 Done when)", function()
	before_boot(on)

	it("hides a pooled frame again for an enemy and gives it back for a friend", function()
		local plate = show("nameplate1", "orc")
		local f = V().FrameOf(plate)
		Mock.plates.Hide("nameplate1")
		eq(alphaOf(unitFrameOf(plate)), 1, "given back at NAME_PLATE_UNIT_REMOVED: clean in the pool")
		falsy(f:IsShown())
		isNil(V().ForUnit("nameplate1"))
		truthy(show("nameplate4", "guard") == plate, "the same frame for a friend")
		eq(alphaOf(unitFrameOf(plate)), 1)
		falsy(f:IsShown())
		Mock.plates.Hide("nameplate4")
		truthy(show("nameplate7", "boar") == plate, "and for an enemy again")
		eq(alphaOf(unitFrameOf(plate)), 0)
		truthy(f:IsShown())
		truthy(V().ForUnit("nameplate7") == f)
		eq(V().stats.made, 1)
		noOtherTouch()
	end)

	it("follows a second NAME_PLATE_UNIT_ADDED without a removal", function()
		local plate = show("nameplate1", "orc")
		Mock.world.units.tokens.nameplate1 = "guard"
		Mock.Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
		eq(alphaOf(unitFrameOf(plate)), 1, "a friend now: given back")
		falsy(V().FrameOf(plate):IsShown())
		Mock.world.units.tokens.nameplate1 = "wolf"
		Mock.Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
		eq(alphaOf(unitFrameOf(plate)), 0)
		truthy(V().FrameOf(plate):IsShown())
	end)
end)

describe("the unit frame not there yet (SPEC-10 §4.2)", function()
	before_boot(on)

	it("tries again at the next frame, once", function()
		local plate = show("nameplate1", "orc", { noUnitFrame = true })
		local f = V().FrameOf(plate)
		falsy(f:IsShown(), "nothing to hide yet: the game's plate")
		truthy(f.pending)
		Mock.plates.GiveUnitFrame("nameplate1")
		Mock.Advance(0.05)
		falsy(f.pending)
		truthy(f:IsShown())
		eq(alphaOf(unitFrameOf(plate)), 0)
		eq(V().stats.retries, 1)
		eq(V().stats["no-frame"], 0)
		noOtherTouch()
	end)

	it("then at each PLATE_UPDATE of the unit, and counts it", function()
		local plate = show("nameplate1", "orc", { noUnitFrame = true })
		local f = V().FrameOf(plate)
		Mock.Advance(0.05)
		Mock.Advance(0.05)
		eq(V().stats.retries, 1, "once at the next frame, not every frame")
		eq(V().stats["no-frame"], 1)
		truthy(f.pending)
		Mock.Fire("UNIT_HEALTH", "nameplate1")
		truthy(f.pending)
		Mock.plates.GiveUnitFrame("nameplate1")
		Mock.Fire("UNIT_HEALTH", "nameplate1")
		falsy(f.pending)
		truthy(f:IsShown())
		eq(alphaOf(unitFrameOf(plate)), 0)
		noOtherTouch()
	end)
end)

describe("the guard (SPEC-10 §5.2)", function()
	before_boot(on)

	it("puts the alpha back when the game raises it or shows the frame, without entering its own hook", function()
		local plate = show("nameplate1", "orc")
		local uf = unitFrameOf(plate)
		Mock.plates.GameSetAlpha(uf, 1)
		eq(alphaOf(uf), 0)
		eq(CP().guardStats.returned, 1, "once: our own SetAlpha(0) does not come back to the guard")
		eq(V().stats.returned, 1)
		Mock.plates.GameShow(uf)
		eq(alphaOf(uf), 0)
		eq(V().stats.returned, 2)
		Mock.plates.GameSetAlpha(uf, 0)
		eq(V().stats.returned, 2, "the game hiding it too is not a return")
		noOtherTouch()
	end)

	it("does nothing once the frame is given back or the plates are off", function()
		local plate = show("nameplate1", "orc")
		local uf = unitFrameOf(plate)
		Mock.plates.Hide("nameplate1")
		Mock.plates.GameSetAlpha(uf, 0.5)
		eq(alphaOf(uf), 0.5)
		eq(V().stats.returned, 0)
		local other = show("nameplate2", "wolf")
		setting("enabled", false)
		Mock.plates.GameSetAlpha(unitFrameOf(other), 0.7)
		Mock.plates.GameShow(unitFrameOf(other))
		eq(alphaOf(unitFrameOf(other)), 0.7)
		eq(V().stats.returned, 0)
		eq(CP().guardStats.returned, 0)
	end)

	it("keeps its plate however often the game puts its own back (every UNIT_FLAGS of a fight)", function()
		local plate = show("nameplate1", "orc")
		local uf, f = unitFrameOf(plate), V().FrameOf(plate)
		Mock.combat.Enter()
		for _ = 1, 40 do
			Mock.Fire("UNIT_FLAGS", "nameplate1")   -- the game's frame sets its alpha to 1 first (mock, as Forever's)
			eq(alphaOf(uf), 0, "hidden again within the same event")
			truthy(f:IsShown(), "and the plate stays ours")
			Mock.Advance(0.1)
		end
		eq(V().stats.returned, 40)
		for _ = 1, 40 do Mock.plates.GameSetAlpha(uf, 1) end   -- in one instant too
		eq(alphaOf(uf), 0)
		truthy(f:IsShown())
		Mock.combat.Leave()
		noOtherTouch()
	end)
end)

describe("an enemy that changes (SPEC-10 §4.2, NP-16)", function()
	before_boot(on)

	it("gives the plate back when the enemy becomes a friend, and takes it when it becomes an enemy", function()
		local plate = show("nameplate1", "boar")
		local uf, f = unitFrameOf(plate), V().FrameOf(plate)
		Mock.units.Get("boar").reaction = 5
		Mock.units.Get("boar").hostile = false
		Mock.Fire("UNIT_FACTION", "nameplate1")
		eq(R().Entry("nameplate1").kind, "friendly")
		eq(alphaOf(uf), 1)
		falsy(f:IsShown())
		Mock.units.Get("boar").reaction = 2
		Mock.units.Get("boar").hostile = true
		Mock.Fire("UNIT_FLAGS", "nameplate1")
		eq(R().Entry("nameplate1").kind, "enemy")
		eq(alphaOf(uf), 0)
		truthy(f:IsShown())
		noOtherTouch()
	end)
end)

describe("turning the plates on and off (SPEC-10 §4.4)", function()
	before_boot(on)

	it("gives every game plate back at once, in combat too, and takes them again", function()
		local plates = {}
		for i = 1, 5 do plates[i] = show("nameplate" .. i, "orc") end
		Mock.combat.Enter()
		setting("enabled", false)
		falsy(V().Active())
		for i = 1, 5 do
			eq(alphaOf(unitFrameOf(plates[i])), 1, "given back " .. i)
			falsy(V().FrameOf(plates[i]):IsShown())
		end
		eq(CP().HiddenCount(), 0)
		falsy(R().Wanted("plates"))
		for _, event in ipairs(R().DISPLAY_EVENTS) do falsy(R().registered[event], event) end
		eq(Mock.Listeners("ADDON_ACTION_BLOCKED"), 0)
		setting("enabled", true)
		truthy(V().Active())
		for i = 1, 5 do eq(alphaOf(unitFrameOf(plates[i])), 0, "hidden again " .. i) end
		Mock.combat.Leave()
		eq(V().stats.made, 5)
		noOtherTouch()
	end)

	it("gives every game plate back at PLAYER_LOGOUT", function()
		local a, b = show("nameplate1", "orc"), show("nameplate2", "wolf")
		Mock.combat.Enter()
		Mock.Fire("PLAYER_LOGOUT")
		eq(alphaOf(unitFrameOf(a)), 1)
		eq(alphaOf(unitFrameOf(b)), 1)
		eq(CP().HiddenCount(), 0)
	end)

	it("changes only its own scale with the scale (§10), from 50 to 200 %", function()
		local plate = show("nameplate1", "orc")
		eq(V().FrameOf(plate):GetScale(), 1)
		for _, value in ipairs({ 1.25, 0.8, 0.5, 2, 1.05 }) do
			setting("scale", value)
			near(V().FrameOf(plate):GetScale(), value, 1e-9)
		end
		noOtherTouch()
	end)

	it("takes a scale that is none for the default, and rounds what Set is given", function()
		local plate = show("nameplate1", "orc")
		setting("scale", 1.5)
		AzerothThreatwardenDB.settings.plates.scale = "big"   -- a damaged value that got past the load
		Mock.ns.Bus.Emit("CONFIG_LOADED")
		eq(V().FrameOf(plate):GetScale(), 1)
		AzerothThreatwardenDB.settings.plates.scale = 3
		Mock.ns.Bus.Emit("CONFIG_LOADED")
		eq(V().FrameOf(plate):GetScale(), 1)
		truthy(Mock.ns.Config:Set("account.settings.plates.scale", 0.83))
		near(Mock.ns.Config:Get("account.settings.plates.scale"), 0.85, 1e-9)
		near(V().FrameOf(plate):GetScale(), 0.85, 1e-9)
		falsy(Mock.ns.Config:Set("account.settings.plates.scale", 0.45))
		falsy(Mock.ns.Config:Set("account.settings.plates.scale", 2.05))
		falsy(Mock.ns.Config:Set("account.settings.plates.scale", "1"))
		falsy(Mock.ns.Config:Set("account.settings.plates.size", "large"))
	end)

	it("stops at an addon of §9 loaded later, gives the plates back and keeps its name", function()
		local plate = show("nameplate1", "orc")
		Mock.plates.LoadAddon("Kui_Nameplates")
		Mock.Fire("ADDON_LOADED", "Kui_Nameplates")
		falsy(V().Active())
		eq(R().stoppedBy, "Kui_Nameplates")
		eq(Mock.ns.Compat.Capability("plates"), "off")
		eq(alphaOf(unitFrameOf(plate)), 1)
		show("nameplate2", "wolf")
		eq(alphaOf(unitFrameOf(Mock.plates.FrameOf("nameplate2"))), 1)
		contains(table.concat(R().DebugLines(), "\n"), "plates: off (Kui_Nameplates)")
	end)
end)

-- #176: the registry already runs for another consumer (the cast watch of M17.3, the pre-aggro hint): turning the
-- plates on starts no sweep, and the plates already on screen must still become ours (SPEC-10 §4.4).
describe("turning the plates on while the registry already runs (SPEC-10 §4.4, #176)", function()
	before_boot(function(M)
		world(M)
		M.features = { plates = true, classadvice = true, tactics = true }
	end)

	it("claims the enemy plates already on screen and leaves a friend's to the game", function()
		truthy(R().Wanted("tactics"), "the cast watch keeps the registry running")
		setting("enabled", false)
		falsy(V().Active())
		local orc = show("nameplate3", "orc")
		local guard = show("nameplate5", "guard")
		truthy(R().Entry("nameplate3"))
		eq(alphaOf(unitFrameOf(orc)), 1)
		setting("enabled", true)
		truthy(V().Active())
		notNil(V().FrameOf(orc), "found on screen")
		truthy(V().FrameOf(orc):IsShown())
		truthy(V().ForUnit("nameplate3") == V().FrameOf(orc))
		eq(alphaOf(unitFrameOf(orc)), 0)
		eq(alphaOf(unitFrameOf(guard)), 1, "a friend's plate stays the game's")
		isNil(V().ForUnit("nameplate5"))
		noOtherTouch()
	end)

	it("claims them once, in combat too, through an off and on", function()
		local orc = show("nameplate1", "orc")
		local f = V().FrameOf(orc)
		Mock.combat.Enter()
		setting("enabled", false)
		eq(alphaOf(unitFrameOf(orc)), 1)
		setting("enabled", true)
		truthy(V().FrameOf(orc) == f)
		truthy(f:IsShown())
		eq(alphaOf(unitFrameOf(orc)), 0)
		Mock.combat.Leave()
		eq(V().stats.made, 1)
		noOtherTouch()
	end)
end)

describe("turning the plates on while the pre-aggro hint runs the registry (SPEC-10 §4.4, #176)", function()
	before_boot(on)

	it("claims the enemy plate already on screen", function()
		setting("enabled", false)
		R().Want("preaggro", true)
		local wolf = show("nameplate2", "wolf")
		setting("enabled", true)
		truthy(V().Active())
		notNil(V().FrameOf(wolf))
		truthy(V().FrameOf(wolf):IsShown())
		eq(alphaOf(unitFrameOf(wolf)), 0)
		R().Want("preaggro", false)
	end)
end)

describe("another nameplate addon at login (SPEC-10 §9, NP-08)", function()
	before_boot(function(M)
		on(M)
		M.plates.LoadAddon("Plater")
	end)

	it("draws no plate, registers no display event and touches no frame; the reason is kept", function()
		show("nameplate1", "orc")
		falsy(V().Active())
		truthy(V().enabled)
		eq(R().stoppedBy, "Plater")
		eq(V().stats.made, 0)
		for _, event in ipairs(R().DISPLAY_EVENTS) do falsy(R().registered[event], event) end
		deepEq(Mock.plates.Touches(), {})
		contains(table.concat(R().DebugLines(), "\n"), "plates: off (Plater)")
	end)
end)

describe("the fallback when the alpha cannot be set in combat (SPEC-10 §5.3)", function()
	before_boot(on)

	it("keeps the game's plate for a new enemy in combat after a blocked action, until the fight ends", function()
		local before = show("nameplate1", "orc")
		Mock.plates.BlockAlpha("combat")
		Mock.combat.Enter()
		local a = show("nameplate2", "wolf")
		eq(Mock.ns.Diagnostics.actions.blockedOurs, 1)
		falsy(CP().alphaInCombat)
		eq(V().stats.fallback, 1)
		eq(alphaOf(unitFrameOf(a)), 1, "the game's plate")
		falsy(V().FrameOf(a):IsShown(), "one image (NP-13)")
		eq(alphaOf(unitFrameOf(before)), 0, "hidden before the fight: still ours")
		local b = show("nameplate3", "boar")
		eq(Mock.ns.Diagnostics.actions.blockedOurs, 1, "no second try in combat")
		eq(alphaOf(unitFrameOf(b)), 1)
		-- the game shows a hidden frame again in combat: given up, not fought
		Mock.plates.GameSetAlpha(unitFrameOf(before), 1)
		eq(alphaOf(unitFrameOf(before)), 1)
		falsy(V().FrameOf(before):IsShown())
		eq(V().stats.lost, 1)
		-- off in combat: what cannot be given back stays ours until the fight ends
		Mock.combat.Leave()
		for _, plate in ipairs({ before, a, b }) do
			eq(alphaOf(unitFrameOf(plate)), 0)
			truthy(V().FrameOf(plate):IsShown())
		end
		eq(Mock.ns.Diagnostics.actions.blockedOurs, 1)
		noOtherTouch()
	end)

	it("stays off after a blocked action that is not about the alpha", function()
		show("nameplate1", "orc")
		Mock.combat.Enter()
		Mock.Fire("ADDON_ACTION_BLOCKED", "AzerothThreatwarden", "Button:SetAttribute()")
		Mock.Fire("ADDON_ACTION_FORBIDDEN", "AzerothThreatwarden", "CastSpellByName()")
		eq(V().stats.blocked, 2, "counted")
		truthy(CP().alphaInCombat)
		eq(V().stats.fallback, 0)
		local a = show("nameplate2", "wolf")
		eq(alphaOf(unitFrameOf(a)), 0)
		truthy(V().FrameOf(a):IsShown(), "a new enemy in the fight gets our plate")
		Mock.combat.Leave()
		noOtherTouch()
	end)

	it("comes on when the client does not name the blocked function", function()
		for _, name in ipairs({ "UNKNOWN()", Mock.Secret("string") }) do
			CP().alphaInCombat = true
			Mock.combat.Enter()
			Mock.Fire("ADDON_ACTION_BLOCKED", "AzerothThreatwarden", name)
			falsy(CP().alphaInCombat)
			Mock.combat.Leave()
		end
		eq(V().stats.fallback, 2)
	end)

	it("keeps its own plate on screen when it cannot give the game's back in combat", function()
		local plate = show("nameplate1", "orc")
		CP().alphaInCombat = false
		Mock.combat.Enter()
		setting("enabled", false)
		eq(alphaOf(unitFrameOf(plate)), 0, "the alpha waits for the end of the fight")
		truthy(V().FrameOf(plate):IsShown(), "one image (NP-13)")
		Mock.combat.Leave()
		eq(alphaOf(unitFrameOf(plate)), 1)
		falsy(V().FrameOf(plate):IsShown())
		eq(CP().HiddenCount(), 0)
	end)

	-- #177: the frame that could not be given back in combat goes to a new enemy in the same fight (SPEC-10 §4.3).
	it("keeps our plate on a new enemy that got a pooled frame in the fight (#177)", function()
		local plate = show("nameplate1", "orc")
		CP().alphaInCombat = false
		Mock.combat.Enter()
		Mock.plates.Hide("nameplate1")
		local again = show("nameplate2", "wolf")
		truthy(again == plate, "the same pooled frame")
		Mock.combat.Leave()
		local f = V().FrameOf(plate)
		truthy(V().ForUnit("nameplate2") == f)
		truthy(f:IsShown(), "the live enemy keeps our plate")
		eq(alphaOf(unitFrameOf(plate)), 0)
		noOtherTouch()
	end)
end)

describe("the cost (SPEC-10 §11)", function()
	-- One tick of the monitor with 40 reads may cost 220 000 instructions and 48 bytes (Tests/long/test_monitor_budget.lua,
	-- SPEC-01 §5.1), and the counts here are made the same way (T.instructions in blocks of 100, the mean of SECONDS).
	-- M14.4, with empty frames, measured 147 000 instructions and 2 bytes per second and 298 000 to turn the plates on
	-- with 40 plates on screen (the registry's sweep, 40 plates taken, the events registered; two ticks, since the sweep
	-- asks the 12 questions of SPEC-10 §2.1 and §6 for each of 40 units, at the switch and after a loading screen only).
	-- With the parts of M14.5 a health event fills a bar (220 of them in the second) and a plate taken fills every part:
	-- one second of a fight measures 368 000, so its budget is two ticks too (SPEC-10 §11, SPEC-09 Q74); turning on
	-- measures 435 000. M14.6 adds the cast bar: 10 of the 40 mobs cast (a bar filled at each start, ended at each stop)
	-- and turning on asks each enemy whether it casts, which took turning on to 492 000; the registry now asks its
	-- questions through Compat.OwnUnit (its own tokens are not checked for secrecy again), so one second measures
	-- 396 000 and turning on 422 000 (SPEC-10 §11).
	local BUDGET = { instructions = 440000, bytes = 48, turnOn = 440000 }
	local SECONDS = 20

	before_boot(function(M)
		M.features = { plates = true }
		for i = 1, 50 do M.units.Add("m" .. i, { hostile = true, classification = i % 4 == 0 and "elite" or "normal" }) end
		for k = 1, 10 do M.units.Get("m" .. k * 3).cast = { kind = "cast", notInterruptible = k % 2 == 0 } end
	end)

	-- 200 UNIT_HEALTH, 20 UNIT_MAXHEALTH, 10 casts started and ended, 4 changes of target, 2 RAID_TARGET_UPDATE, 10 plates
	-- removed and 10 added from the pool. The events go to the registry's handler, as the client's dispatch does.
	local function second()
		local On, list = R().OnEvent, R().TOKEN_LIST
		for k = 1, 200 do On("UNIT_HEALTH", list[k % 40 + 1]) end
		for k = 1, 20 do On("UNIT_MAXHEALTH", list[k * 2 - 1]) end
		for k = 1, 10 do
			On("UNIT_SPELLCAST_START", list[k * 3])
			On("UNIT_SPELLCAST_STOP", list[k * 3])
		end
		for _ = 1, 4 do On("PLAYER_TARGET_CHANGED") end
		for _ = 1, 2 do On("RAID_TARGET_UPDATE") end
		for k = 31, 40 do On("NAME_PLATE_UNIT_REMOVED", list[k]) end
		for k = 31, 40 do On("NAME_PLATE_UNIT_ADDED", list[k]) end
	end

	local function forty()
		for i = 1, 40 do show("nameplate" .. i, "m" .. i) end
		eq(CP().HiddenCount(), 40)
		Mock.plates.Quiet(true)
	end

	it("stays within two ticks of the monitor in work for one second of 40 plates", function()
		forty()
		second()
		local work = T.instructions(function() for _ = 1, SECONDS do second() end end) / SECONDS
		T.log(("one second of 40 plates: %.0f instructions (budget %d)"):format(work, BUDGET.instructions))
		truthy(work <= BUDGET.instructions, "instructions: " .. work)
		eq(CP().HiddenCount(), 40)
		eq(V().stats.hides, 40 + 10 * (SECONDS + 1), "every plate added again was hidden again")
		eq(Mock.ns.Plates.stats.castStarted, 10 * (SECONDS + 2), "the casting mobs, at turning on and in each second")
		eq(Mock.ns.PlateParts.stats.casts, 10 * (SECONDS + 2), "a bar for each cast")
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	-- The bytes of one second after the warm-up: SECONDS seconds after a full collection and one settle second with the
	-- collector stopped, the least of BATCHES measures, as the monitor's, the timeline's and the alerts' budgets count
	-- them. A full collection may halve the interpreter's own arrays (its stack, its table of strings), and their growing
	-- back inside one measure is the interpreter's, not the plates': it made this test fail once on CI (124.3 bytes a
	-- second, M14.4's main run) and never again. An allocation of the plates is in every measure, so the least of them
	-- still shows it.
	local BATCHES = 3
	local function bytesPerSecond()
		local grown = math.huge
		for _ = 1, BATCHES do
			collectgarbage("collect")
			collectgarbage("stop")
			second()   -- a full collection shrinks the interpreter's own buffers: they grow back once, in this second
			local before = collectgarbage("count")
			for _ = 1, SECONDS do second() end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		return grown * 1024 / SECONDS
	end

	-- The mock's SetVertexColor makes a table at each call (the fill of a cast bar is painted at each cast, M14.6):
	-- written into place, as Tests/long/test_monitor_budget.lua does, so that what is counted is the addon's.
	local function quietVertex()
		local Widget = getmetatable(UIParent).__index
		Widget.SetVertexColor = function(self, r, g, b, a)
			local c = rawget(self, "_vertex")
			if not c then
				c = {}
				self._vertex = c
			end
			c[1], c[2], c[3], c[4] = r, g, b, a or 1
		end
	end

	it("allocates nothing after the warm-up", function()
		forty()
		quietVertex()
		for _ = 1, 3 do second() end
		local grown = bytesPerSecond()
		T.log(("one second of 40 plates: %.1f bytes allocated (budget %d)"):format(grown, BUDGET.bytes))
		truthy(grown <= BUDGET.bytes, "bytes per second: " .. grown)
		eq(CP().HiddenCount(), 40)
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	-- Lua 5.1 rehashes a reused table when a key it holds nil, or found nil at a collection, gets a value again: the
	-- registry's entries, the plates' token table and Compat's hidden frames never set a key back to nil (false, or the
	-- old fields of an entry no longer handed out). Before, a registry entry was rehashed twice for each plate removed
	-- and added (freed and allocated again: the sum of one measure did not show it). A collection while plates are
	-- removed, then the plates back: still nothing allocated, and the plates removed read as gone meanwhile.
	it("allocates nothing after a collection that found plates removed", function()
		local On, list = R().OnEvent, R().TOKEN_LIST
		forty()
		quietVertex()
		for _ = 1, 3 do second() end
		local plate = Mock.plates.FrameOf(list[31])
		for k = 31, 37 do On("NAME_PLATE_UNIT_REMOVED", list[k]) end
		isNil(V().ForUnit(list[31]), "no frame for a token removed (false inside)")
		isNil(R().Entry(list[31]))
		falsy(CP().IsHidden(plate))
		eq(CP().HiddenCount(), 33, "the frames given back are not counted")
		collectgarbage("collect")
		for k = 31, 37 do On("NAME_PLATE_UNIT_ADDED", list[k]) end
		local grown = bytesPerSecond()
		T.log(("after that collection: %.1f bytes allocated (budget %d)"):format(grown, BUDGET.bytes))
		truthy(grown <= BUDGET.bytes, "bytes per second: " .. grown)
		eq(CP().HiddenCount(), 40)
		for k = 31, 37 do truthy(V().ForUnit(list[k]):IsShown()) end
		eq(Mock.ns.Bus.errorCount, 0)
	end)

	describe("with the threat on the plates (M15.3, SPEC-10 §15.9)", function()
		-- 40 badges; each plate's number changes once in the second (at most 40 reads a second, §15.9), 10 states
		-- change, and EVERY plate has an advice with a threat tool (M15.7, one advice per plate), the 10 whose state
		-- changes with another advice too: three ticks of the monitor in all (Q81). The data are measured by
		-- Tests/long/test_plate_budget.lua, so the slots are written by hand here.
		local THREE_TICKS = 660000
		before_boot(function(M) M.features = { plates = true, platethreat = true, multitarget = false } end)

		local slots, ticks = {}, 0
		local function threatSecond()
			second()
			ticks = ticks + 1
			local list, Emit = R().TOKEN_LIST, Mock.ns.Bus.Emit
			for i = 1, 40 do
				local s = slots[list[i]]
				s.number = 60 + (ticks + i) % 2
				if i <= 10 then s.state = (ticks % 2 == 0) and "SAFE" or "WARNING" end
				if i <= 10 then s.advice = (ticks % 2 == 0) and "COACH_SHORT_WARNING" or "COACH_SHORT_DANGER" end
				Emit("PLATE_THREAT_CHANGED", list[i])
			end
		end

		local function setup()
			local list = R().TOKEN_LIST
			for i = 1, 40 do
				slots[list[i]] = { state = "SAFE", reason = false, holds = i % 4 == 0, number = 60, numberKind = "percent",
					arrow = "up", low = false, timeIn = false, predict = false,
					advice = "COACH_SHORT_WARNING", tool = -1 }
			end
			Mock.ns.PlateThreat.Of = function(unit) return slots[unit] end
			-- the game gives the threat tool's name and icon (the core's Coach.PlateToolFace, tested in test_plate_advice)
			Mock.ns.PlateThreat.ToolFace = function() return "Feint", 132294, false, 25302 end
			forty()
			for i = 1, 40 do Mock.ns.Bus.Emit("PLATE_THREAT_CHANGED", list[i]) end
			eq(Mock.ns.PlateBadges.stats.built, 40)
		end

		it("stays within three ticks of the monitor in work for one second of 40 plates", function()
			setup()
			threatSecond()
			local work = T.instructions(function() for _ = 1, SECONDS do threatSecond() end end) / SECONDS
			T.log(("one second of 40 plates with the threat: %.0f instructions (budget %d)"):format(work, THREE_TICKS))
			truthy(work <= THREE_TICKS, "instructions: " .. work)
			eq(Mock.ns.Bus.errorCount, 0)
		end)

		it("allocates nothing after the warm-up", function()
			setup()
			quietVertex()
			-- the mock's SetTexCoord makes a table at each call (the pill's icon at each of the 10 state changes)
			local Widget = getmetatable(UIParent).__index
			Widget.SetTexCoord = function(self, a, b, c, d)
				local t = rawget(self, "_texCoord")
				if not t then
					t = {}
					self._texCoord = t
				end
				t[1], t[2], t[3], t[4] = a, b, c, d
			end
			-- and its SetPoint (a point set again is written into place: the mock's own record is not the addon's)
			Widget.SetPoint = function(self, point, relativeTo, relativePoint, x, y)
				if type(relativeTo) == "number" then relativeTo, relativePoint, x, y = nil, nil, relativeTo, relativePoint end
				local points = self._points
				local at = #points + 1
				for i = 1, #points do
					if points[i][1] == point then at = i break end
				end
				local p = points[at]
				if not p then
					p = {}
					points[at] = p
				end
				p[1], p[2], p[3], p[4], p[5] = point, relativeTo or self._parent, relativePoint or point, x or 0, y or 0
			end
			-- and the duration object the game hands out for a tool's cooldown (a plate that appears with a tool asks it)
			local duration = C_Spell.GetSpellCooldownDuration(25302, true)
			C_Spell.GetSpellCooldownDuration = function() return duration end
			-- and its SetTextColor (the advice takes the badge's colour at each change)
			Widget.SetTextColor = function(self, r, g, b, a)
				local c = rawget(self, "_textColor")
				if not c then
					c = {}
					self._textColor = c
				end
				c[1], c[2], c[3], c[4] = r, g, b, a or 1
			end
			for _ = 1, 3 do threatSecond() end
			local grown = math.huge
			for _ = 1, 3 do
				collectgarbage("collect")
				collectgarbage("stop")
				threatSecond()
				local before = collectgarbage("count")
				for _ = 1, SECONDS do threatSecond() end
				grown = math.min(grown, collectgarbage("count") - before)
				collectgarbage("restart")
			end
			grown = grown * 1024 / SECONDS
			T.log(("one second of 40 plates with the threat: %.1f bytes (budget %d)"):format(grown, BUDGET.bytes))
			truthy(grown <= BUDGET.bytes, "bytes per second: " .. grown)
		end)
	end)

	describe("with the threat and the call icons (M18.5, SPEC-10 §16.12)", function()
		-- The second of §15.9 as above, plus the call icons: all 40 plates have one, 10 of them move to another icon
		-- (the collision rule) and 10 advice lines come or go, which moves their icons. The three ticks stay (§16.12).
		local THREE_TICKS = 660000
		before_boot(function(M)
			M.features = { plates = true, platethreat = true, callicons = true, multitarget = false }
		end)

		local slots, icons, ticks = {}, {}, 0
		local function callSecond()
			second()
			ticks = ticks + 1
			local list, Emit = R().TOKEN_LIST, Mock.ns.Bus.Emit
			for i = 1, 40 do
				local s = slots[list[i]]
				s.number = 60 + (ticks + i) % 2
				if i <= 10 then
					s.state = (ticks % 2 == 0) and "SAFE" or "WARNING"
					s.advice = (ticks % 2 == 0) and "COACH_SHORT_WARNING" or false
				end
				Emit("PLATE_THREAT_CHANGED", list[i])
			end
			for i = 1, 10 do
				icons[list[i]] = (ticks + i) % 12 + 1
				Emit("CALL_ICONS_CHANGED", list[i])
			end
		end

		local function setup()
			local list = R().TOKEN_LIST
			for i = 1, 40 do
				slots[list[i]] = { state = "SAFE", reason = false, holds = i % 4 == 0, number = 60, numberKind = "percent",
					arrow = "up", low = false, timeIn = false, predict = false, advice = "COACH_SHORT_WARNING", tool = -1 }
				icons[list[i]] = i % 12 + 1
			end
			Mock.ns.PlateThreat.Of = function(unit) return slots[unit] end
			Mock.ns.PlateThreat.ToolFace = function() return "Feint", 132294, false, 25302 end
			-- the choice itself is measured by Tests/long/test_plate_budget.lua: what each plate shows is written here
			Mock.ns.CallIcons.Of = function(unit) return icons[unit] or false end
			forty()
			for i = 1, 40 do Mock.ns.Bus.Emit("PLATE_THREAT_CHANGED", list[i]) end
			eq(Mock.ns.PlateCall.stats.built, 40)
		end

		it("stays within three ticks of the monitor in work for one second of 40 plates", function()
			setup()
			callSecond()
			local work = T.instructions(function() for _ = 1, SECONDS do callSecond() end end) / SECONDS
			T.log(("one second of 40 plates with call icons: %.0f instructions (budget %d)"):format(work, THREE_TICKS))
			truthy(work <= THREE_TICKS, "instructions: " .. work)
			eq(Mock.ns.Bus.errorCount, 0)
		end)

		it("draws an icon that moves without making anything", function()
			setup()
			for _ = 1, 3 do callSecond() end
			local f = V().ForUnit("nameplate1")
			local children, regions = select("#", f.call.holder:GetChildren()), select("#", f.call.holder:GetRegions())
			for _ = 1, 12 do callSecond() end
			eq(select("#", f.call.holder:GetChildren()), children)
			eq(select("#", f.call.holder:GetRegions()), regions)
			eq(Mock.ns.PlateCall.stats.built, 40)
		end)
	end)

	it("turns on with 40 plates on screen within two ticks of the monitor", function()
		setting("enabled", false)
		for i = 1, 40 do show("nameplate" .. i, "m" .. i) end
		setting("enabled", true)   -- the frames are made and the hooks set once (the warm-up)
		setting("enabled", false)
		Mock.plates.Quiet(true)
		local work = T.instructions(function() setting("enabled", true) end)
		T.log(("turning on with 40 plates: %d instructions (budget %d)"):format(work, BUDGET.turnOn))
		truthy(work <= BUDGET.turnOn, "instructions: " .. work)
		eq(CP().HiddenCount(), 40)
	end)
end)
