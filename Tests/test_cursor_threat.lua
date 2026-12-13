-- Your threat near the cursor (M20.5, SPEC-11 §4, issue #214): Data/MouseThreat.lua (the sources, one read of its own
-- every 0.2 s, the forms of the threat list) and Vigilwarden's UI/CursorThreat.lua (only in combat, over a hostile
-- mouseover that has the player on its list; nothing out of combat; the place, the size and the opacity). The numbers of
-- the mock are assumptions until the M0 probe (Tests/mock/70_threat.lua).

local MODULE = "AzerothThreatwarden_Vigilwarden"
local ENABLED = "account.settings.vigil.cursor.enabled"

before_boot(function(M)
	M.features = { vigilwarden = true, cursorthreat = true, monitor = true, multitarget = false, recording = false }
end)

local function ns() return Mock.ns end
local function Mouse() return ns().MouseThreat end
local function Cursor() return Mock.moduleNs[MODULE].cursor end
local function frame() return Cursor().frame end
local function set(key, value) truthy(ns().Config:Set("account.settings.vigil.cursor." .. key, value), key) end
local function shown() return frame() ~= nil and frame():IsShown() end
local function number() return frame().number:GetText() end
local function word() return frame().word:GetText() end
local function note() return frame().note:GetText() end
local function L(key) return ns().L[key] end

-- A pull: the boss is the target (the monitored mob), add1 is not watched by anything but the pointer.
local function newPull(def)
	def = def or {}
	return Fight.new{
		player = def.player or { class = "MAGE", role = "DAMAGER", ranged = true },
		party = def.party or { { key = "tank", role = "TANK" }, { key = "healer", class = "PRIEST", role = "HEALER" } },
		mobs = { { key = "boss", tokens = { "target" } }, { key = "add1" }, { key = "other" } },
	}
end

local function hover(mob)
	Mock.units.SetToken("mouseover", mob)
	Mock.Fire("UPDATE_MOUSEOVER_UNIT")
end

-- The setting on, in combat, the tank holds the boss and add1, the player follows with half the tank's threat.
local function engage(def)
	set("enabled", true)
	local pull = newPull(def)
	pull:start()
	for _, mob in ipairs({ "boss", "add1" }) do pull:threat(mob, "tank", 1000):threat(mob, "player", 500) end
	Mock.Advance(1)
	return pull
end

local function listening()
	return Mouse().listening
end

describe("nothing outside its conditions (CT-01)", function()
	it("is off by default: no event, tick or frame", function()
		local pull = newPull()
		pull:start():threat("add1", "tank", 1000):threat("add1", "player", 500)
		hover("add1")
		Mock.Advance(1)
		falsy(listening())
		falsy(ns().Scheduler.IsRunning("vigil.cursor"))
		isNil(frame())
	end)

	it("makes nothing out of combat, whatever is under the pointer", function()
		set("enabled", true)
		newPull()
		hover("add1")
		Mock.Advance(1)
		falsy(listening())
		falsy(ns().Scheduler.IsRunning("vigil.cursor"))
		isNil(frame())
		eq(Mouse().stats.reads, 0)
	end)

	it("hides at the end of combat and stops listening and ticking", function()
		local pull = engage()
		hover("add1")
		truthy(shown())
		truthy(listening())
		truthy(ns().Scheduler.IsRunning("vigil.cursor"))
		pull:stop()
		Mock.Advance(1)
		falsy(shown())
		falsy(listening())
		falsy(ns().Scheduler.IsRunning("vigil.cursor"))
		isNil(frame():GetScript("OnUpdate"))
	end)

	it("shows nothing for a friend, a dead mob or no mouseover, and stops the tick", function()
		engage()
		hover("tank")
		falsy(shown())
		hover("add1")
		truthy(shown())
		Mock.units.Get("add1").dead = true
		Mock.Advance(0.5)
		falsy(shown())
		falsy(ns().Scheduler.IsRunning("vigil.cursor"))
		Mock.units.Get("add1").dead = false
		hover("add1")
		truthy(shown())
		hover(nil)
		falsy(shown())
		falsy(ns().Scheduler.IsRunning("vigil.cursor"))
	end)

	it("notices the mouseover leaving for nothing without an event", function()
		engage()
		hover("add1")
		Mock.units.SetToken("mouseover", nil)
		Mock.Advance(0.5)
		falsy(shown())
		falsy(ns().Scheduler.IsRunning("vigil.cursor"))
	end)

	it("stops at once when the setting or the module's setting goes off, and comes back in combat", function()
		engage()
		hover("add1")
		set("enabled", false)
		falsy(shown())
		falsy(listening())
		eq(ns().Bus.ListenerCount("CONFIG_CHANGED") > 0, true)
		set("enabled", true)
		Mock.Advance(0.5)
		truthy(shown(), "turned on in the middle of a fight")
		truthy(ns().Config:Set("account.settings.vigil.enabled", false))
		falsy(shown())
		falsy(listening())
	end)

	it("shows nothing for a mob that does not have the player on its list (CT-02)", function()
		local pull = engage()
		pull:threat("other", "tank", 100)
		hover("other")
		falsy(shown())
		truthy(ns().Scheduler.IsRunning("vigil.cursor"), "the pointer is on an enemy: it looks again")
		pull:threat("other", "player", 50)
		Mock.Advance(0.5)
		truthy(shown())
	end)
end)

describe("what it says (SPEC-11 §4.3)", function()
	it("shows the whole scaled percentage, detected", function()
		engage()
		hover("add1")
		eq(number(), "38%")
		eq(word(), "")
		eq(note(), L("CAT_DETECTED"))
		truthy(frame().icon:IsShown())
		eq(Mouse().stats.lastSource, "own")
	end)

	it("shows the number the threat list shows, for the monitored mob, without a read of its own", function()
		engage()
		hover("boss")
		local row = ns().ThreatModel.RowOf("player")
		eq(Mouse().stats.lastSource, "monitor")
		eq(number(), ("%d%%"):format(math.floor(row.record.scaledPercent + 0.5)))
		eq(Mouse().stats.reads, 0)
	end)

	it("shows the state word and no number with state only", function()
		local pull = engage()
		pull:outcome("state")
		hover("add1")
		eq(number(), "")
		eq(word(), L("STATE_SAFE"))
		eq(note(), L("VIGIL_CURSOR_STATE"))
	end)

	it("says Unknown with the reason on a mob the player fights, and nothing on another", function()
		local pull = engage()
		pull:outcome("none")
		Mock.units.Get("add1").combat = true
		hover("add1")
		truthy(shown())
		eq(word(), L("STATE_UNKNOWN"))
		eq(number(), "")
		eq(note(), L("WHY_SECRET"))
		Mock.units.Get("other").combat = false
		hover("other")
		falsy(shown(), "not fought: no line")
	end)

	it("gives the tank holding the mob the percentage of the list, with its margin as the state", function()
		set("enabled", true)
		local pull = newPull({ player = { class = "WARRIOR", role = "TANK" }, party = { { key = "healer",
			class = "PRIEST", role = "HEALER" } } })
		pull:start():threat("add1", "player", 1000):threat("add1", "healer", 100)
		Mock.Advance(1)
		hover("add1")
		eq(Mouse().stats.leads, 1, "the lead of the holder is read like the plates read it")
		eq(number(), "100%")
		eq(Mouse().Read().state, "SAFE", "its margin over the healer is wide")
	end)

	it("has the icon of the state, and a hysteresis per mob", function()
		local pull = engage()
		hover("add1")
		eq(Mouse().Read().state, "SAFE")
		pull:threat("add1", "player", 1070)   -- 82.3 %: WARNING
		Mock.Advance(0.5)
		eq(Mouse().Read().state, "WARNING")
		pull:threat("add1", "player", 1040)   -- 80 %: inside the hysteresis
		Mock.Advance(2)
		eq(Mouse().Read().state, "WARNING")
		pull:threat("add1", "player", 500)
		Mock.Advance(2)
		eq(Mouse().Read().state, "SAFE")
	end)

	it("reads at most once every 0.2 s of its own, at any pace of the events", function()
		engage()
		hover("add1")
		local before = Mouse().stats.reads
		for _ = 1, 50 do
			Mock.Fire("UPDATE_MOUSEOVER_UNIT")
			Mock.Advance(0.02)
		end
		truthy(Mouse().stats.reads - before <= 6, "1 second: at most 5 reads and one more")
		truthy(shown())
	end)

	it("is nothing in demo mode", function()
		engage()
		hover("add1")
		ns().Demo.IsActive = function() return true end
		isNil(Mouse().Read())
	end)
end)

describe("the marks (SPEC-11 §4.3)", function()
	before_boot(function(M) M.features = { vigilwarden = true, cursorthreat = true, accessibility = true } end)

	it("takes the word in place of the icon with *Words only*, and keeps the number", function()
		engage()
		truthy(ns().Config:Set("account.settings.marks", "text"))
		eq(ns().Theme.MarksMode(), "text")
		hover("add1")
		falsy(frame().icon:IsShown())
		eq(word(), L("STATE_SAFE"))
		eq(number(), "38%")
	end)

	it("keeps the number with *Icons only*", function()
		engage()
		truthy(ns().Config:Set("account.settings.marks", "icons"))
		hover("add1")
		truthy(frame().icon:IsShown())
		eq(number(), "38%")
	end)
end)

describe("the frame (SPEC-11 §4.4, CT-03)", function()
	it("never takes the mouse, is a tooltip layer and stays on the screen", function()
		engage()
		hover("add1")
		local f = frame()
		falsy(f:IsMouseEnabled())
		eq(f:GetFrameStrata(), "TOOLTIP")
		contains(Mock.ReadSource(MODULE .. "/UI/CursorThreat.lua"), "f:SetClampedToScreen(true)")
	end)

	it("has its top left corner at the offset from the pointer, in points, and follows it", function()
		engage()
		Mock.cursor = { x = 400, y = 300 }
		hover("add1")
		local f = frame()
		local scale = UIParent:GetEffectiveScale()
		local own = f:GetScale()
		local point, rel, relPoint, x, y = f:GetPoint(1)
		eq(point, "TOPLEFT")
		eq(relPoint, "BOTTOMLEFT")
		truthy(math.abs(x * own - (400 / scale + 16)) < 0.001)
		truthy(math.abs(y * own - (300 / scale - 16)) < 0.001)
		truthy(f:GetScript("OnUpdate"))
		Mock.cursor = { x = 500, y = 200 }
		Mock.RunScript(f, "OnUpdate", 0.01)
		point, rel, relPoint, x, y = f:GetPoint(1)
		truthy(math.abs(x * own - (500 / scale + 16)) < 0.001)
		truthy(math.abs(y * own - (200 / scale - 16)) < 0.001)
	end)

	it("applies offset, size and opacity at once, and the offset does not grow with the size", function()
		engage()
		Mock.cursor = { x = 100, y = 100 }
		hover("add1")
		local f = frame()
		truthy(math.abs(f:GetScale() - 12 / 13) < 0.001)
		truthy(math.abs(f:GetAlpha() - 0.9) < 0.001)
		set("size", 24)
		set("opacity", 50)
		set("x", -20)
		set("y", 40)
		truthy(math.abs(f:GetScale() - 24 / 13) < 0.001)
		truthy(math.abs(f:GetAlpha() - 0.5) < 0.001)
		local _, _, _, x, y = f:GetPoint(1)
		local scale = UIParent:GetEffectiveScale()
		truthy(math.abs(x * f:GetScale() - (100 / scale - 20)) < 0.001)
		truthy(math.abs(y * f:GetScale() - (100 / scale + 40)) < 0.001)
	end)

	it("hides when the client gives no pointer", function()
		engage()
		hover("add1")
		GetCursorPosition = function() return nil end
		Mock.RunScript(frame(), "OnUpdate", 0.01)
		falsy(shown())
	end)

	it("is between 52 and 180 points wide", function()
		engage()
		hover("add1")
		truthy(frame():GetWidth() >= 52 and frame():GetWidth() <= 180)
		eq(frame():GetHeight(), 38)
	end)
end)

describe("the tracker's row (SPEC-11 §4.2)", function()
	before_boot(function(M)
		M.features = { vigilwarden = true, cursorthreat = true, monitor = true, multitarget = true, recording = false }
	end)

	it("is used when the tracker has read the mob within the last second, without a read", function()
		local pull = engage()
		Mock.plates.Show("nameplate2", "add1")
		Mock.Advance(2)
		local m = ns().MobTracker.Get("mob:" .. UnitGUID("nameplate2"))
		truthy(m and m.slot, "add1 has a slot")
		hover("add1")
		eq(Mouse().stats.lastSource, "tracker")
		eq(Mouse().stats.reads, 0)
		eq(number(), "38%")
	end)
end)

describe("the plate's read (SPEC-11 §4.2)", function()
	before_boot(function(M)
		M.features = { vigilwarden = true, cursorthreat = true, monitor = true, plates = true, platethreat = true,
			multitarget = false, recording = false }
	end)

	it("is used when it is fresh, without a read", function()
		engage()
		Mock.plates.Show("nameplate2", "add1")
		Mock.Advance(2)
		truthy(ns().PlateThreat.active, "the plates read")
		hover("add1")
		eq(Mouse().stats.lastSource, "plate")
		eq(Mouse().stats.reads, 0)
		eq(number(), "38%")
	end)
end)

describe("nothing of the mob leaves (CT-06)", function()
	it("puts no name, GUID or value on the Bus, in the debug or in the saved data", function()
		local got = {}
		ns().Bus.On("CONFIG_CHANGED", function(path) got[#got + 1] = tostring(path) end)
		engage()
		hover("add1")
		local text = table.concat(Cursor().DebugLines(), "\n") .. table.concat(got, "\n")
		falsy(text:find("Creature-", 1, true))
		falsy(text:find("add1", 1, true))
		contains(text, "cursor: label shown")
		contains(text, "last source own")
		eq(#Mock.errors, 0)
	end)

	it("allocates nothing per tick after the warm-up", function()
		engage()
		hover("add1")
		Mock.Advance(1)
		ns().Scheduler.Stop("vigil.cursor")
		-- the mock client allocates for its own answers: constant stand-ins, so that only the addon is measured
		local guid = UnitGUID("mouseover")
		UnitExists = function() return true end
		UnitIsDead = function() return false end
		UnitCanAttack = function() return true end
		UnitGUID = function() return guid end
		C_Secrets.ShouldUnitThreatStateBeSecret = function() return false end
		C_Secrets.ShouldUnitThreatValuesBeSecret = function() return false end
		UnitDetailedThreatSituation = function() return false, 0, 40, 44, 440 end
		for _ = 1, 20 do Mouse().Read() end
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			local before = collectgarbage("count")
			for _ = 1, 500 do Mouse().Read() end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		truthy(grown < 4, "grown " .. grown .. " KB over 500 reads")
	end)
end)

describe("without the switch (SPEC-11 §3.4)", function()
	before_boot(function(M) M.features = { vigilwarden = true, cursorthreat = false } end)

	it("has no label, whatever the saved setting", function()
		set("enabled", true)
		local pull = newPull()
		pull:start():threat("add1", "tank", 1000):threat("add1", "player", 500)
		hover("add1")
		Mock.Advance(1)
		falsy(listening())
		isNil(frame())
	end)
end)
