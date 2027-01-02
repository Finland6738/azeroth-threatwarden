-- The distance of group members (M22.4, SPEC-11 §12, §13.4; issue #217): Compat.Range.Member (the position, group members
-- only), the friendly questions of Data/RangeBands.lua, Data/GroupRange.lua (who, the roles, the steps, the stale bands,
-- combat) and UI/GroupRange.lua of Vigilwarden (the labels over the game's frames, never touched, the card). The client's
-- answers are the mock's: `position` = { x, y, map } on a unit (Tests/mock/62_ranges.lua), `distance` for the range
-- questions.

local MODULE = "AzerothThreatwarden_Vigilwarden"
local FRIEND = { { 8149, 5 }, { 17626, 10 }, { 1251, 15 }, { 17757, 20 }, { 13289, 25 }, { 954, 30 }, { 18904, 35 },
	{ 1713, 40 }, { 221316, 45 } }
local HEAL = 2050

local function L() return Mock.ns.L end
local function G() return Mock.ns.GroupRange end
local function RB() return Mock.ns.RangeBands end
local function labels() return Mock.moduleNs[MODULE].group end
local function config() return Mock.ns.Config end
local function set(key, value) truthy(config():Set("account.settings.vigil." .. key, value), key) end
local function on() set("group.enabled", true); Mock.Advance(1.6) end

local function setup(M)
	M.before21 = true
	M.features = { vigilwarden = true, rangebands = true, groupdistance = true }
	for _, row in ipairs(FRIEND) do M.ranges.Item(row[1], row[2]) end
	M.ranges.Learn(HEAL, { min = 0, max = 40, harmful = false, helpful = true })
end

-- A party member `yards` away (both the position and the range answers), on map 1.
local function member(key, yards, def)
	def = def or {}
	def.class = def.class or "PRIEST"
	def.distance = yards
	def.position = def.position or { yards, 0, 1 }
	return Mock.units.Add(key, def)
end

local function me(x, y, map)
	Mock.units.Get("player").position = { x or 0, y or 0, map or 1 }
end

local function party(...)
	me()
	Mock.group.Set({ members = { ... } })
end

local function of(unit) return { G().Of(unit) } end
local function frames() return Mock.raidFrames end

local function asked(kind)
	local n = 0
	for _, entry in ipairs(Mock.ranges.log) do if entry:find("^" .. kind) then n = n + 1 end end
	return n
end

local function positioned(unit)
	for _, entry in ipairs(Mock.ranges.positions) do if entry == unit then return true end end
	return false
end

local function labelText(i)
	local frame = labels().frame
	if not frame then return nil end
	local children = { frame:GetChildren() }
	local child = children[i]
	if not child or not child:IsShown() then return nil end
	for _, region in ipairs({ child:GetRegions() }) do
		if region:GetObjectType() == "FontString" then return region:GetText(), child end
	end
end

describe("the switch and the settings (SPEC-11 §12.5)", function()
	before_boot(setup)

	it("is off by default: nothing is asked, listened, ticked or made", function()
		member("healer", 13)
		party("healer")
		Mock.ranges.ClearLog()
		Mock.Advance(3)
		eq(#Mock.ranges.positions, 0)
		eq(#Mock.ranges.log, 0)
		isNil(G().consumers.labels)
		eq(G().Reason(), "off")
		falsy(Mock.ns.Scheduler.IsRunning(G().TICK))
		falsy(Mock.ns.Scheduler.IsRunning(labels().TICK))
		isNil(labels().frame)
		eq(#Mock.errors, 0)
	end)

	it("with a switch off nothing is asked even with the setting on", function()
		for _, off in ipairs({ "groupdistance", "rangebands", "vigilwarden" }) do
			boot(function(M) setup(M); M.features[off] = false end)
			member("healer", 13)
			party("healer")
			Mock.ranges.ClearLog()
			config():Set("account.settings.vigil.group.enabled", true)
			Mock.Advance(3)
			eq(#Mock.ranges.positions, 0, off)
			eq(#Mock.ranges.log, 0, off)
			falsy(G().Want("labels", true), off)
			eq(#Mock.errors, 0, off)
		end
	end)

	it("turning it off stops the tick, hides the labels and asks nothing more", function()
		member("healer", 13)
		party("healer")
		frames().Party({ "party1" })
		on()
		truthy(labelText(1))
		set("group.enabled", false)
		falsy(Mock.ns.Scheduler.IsRunning(G().TICK))
		falsy(Mock.ns.Scheduler.IsRunning(labels().TICK))
		isNil(labelText(1))
		Mock.ranges.ClearLog()
		Mock.ranges.positions = {}
		Mock.Advance(3)
		eq(#Mock.ranges.positions, 0)
		eq(#Mock.ranges.log, 0)
	end)

	it("adds the part to the card only with its switch and the range bands", function()
		local found = false
		for _, part in ipairs(Mock.ns.Vigil.Available()) do found = found or part.id == "group" end
		truthy(found)
		boot(function(M) setup(M); M.features.rangebands = false end)
		for _, part in ipairs(Mock.ns.Vigil.Available()) do ne(part.id, "group") end
	end)
end)

describe("the position first (SPEC-11 §12.3)", function()
	before_boot(setup)

	it("chooses the step around the distance, at the borders too, and never a number", function()
		local cases = { { 0, 0, 5 }, { 5, 0, 5 }, { 5.1, 5, 10 }, { 13, 10, 15 }, { 20, 15, 20 }, { 44.9, 40, 45 },
			{ 45, 40, 45 }, { 46, 45, math.huge }, { 900, 45, math.huge } }
		local healer = member("healer", 13)
		party("healer")
		on()
		for _, case in ipairs(cases) do
			healer.position = { case[1], 0, 1 }
			healer.distance = nil
			Mock.Advance(0.6)
			deepEq(of("party1"), { case[2], case[3] }, "at " .. case[1])
		end
		eq(asked("spell"), 0, "a position that answers leaves the range questions out")
		eq(#Mock.errors, 0)
	end)

	it("uses the flat distance, not the height", function()
		member("healer", 13, { position = { 0, 12, 1 } })
		party("healer")
		on()
		deepEq(of("party1"), { 10, 15 })
	end)

	it("asks only group members and the player, never anybody else", function()
		local Compat = Mock.ns.Compat
		member("healer", 13)
		Mock.units.Add("boss", { hostile = true, distance = 3, position = { 1, 1, 1 } })
		Mock.units.SetToken("target", "boss")
		Mock.plates.Show("nameplate1", "boss")
		party("healer")
		Mock.ranges.positions = {}
		for _, unit in ipairs({ "target", "nameplate1", "player", "focus", "mouseover", "pet", "party5", "party0",
			"raid41", "raid0x", "party1target", "boss1", Mock.Secret("string"), 7 }) do
			local lo, hi, why = Compat.Range.Member(unit, RB().STEPS)
			eq(why, "no-member", tostring(type(unit)))
			isNil(lo)
			isNil(hi)
		end
		eq(#Mock.ranges.positions, 0)
		on()
		truthy(positioned("party1"))
		falsy(positioned("target"))
		falsy(positioned("nameplate1"))
	end)

	it("asks nothing in an instance, or when the client cannot say", function()
		member("healer", 13)
		party("healer")
		Mock.instance.Set({ type = "party" })
		Mock.ranges.positions = {}
		on()
		eq(#Mock.ranges.positions, 0)
		deepEq(of("party1"), { 10, 15 }, "the range questions answer instead")
		truthy(asked("spell") + asked("item") > 0)
	end)

	it("falls back to the range questions for every reason", function()
		local healer = member("healer", 13)
		party("healer")
		local cases = {
			{ "elsewhere", function() healer.position = { 1, 0, 2 } end },
			{ "secret", function() Mock.ranges.Answer("position", "secret", "party1") end },
			{ "nil", function() Mock.ranges.Answer("position", "nil", "party1") end },
			{ "error", function() Mock.ranges.Answer("position", "error", "party1") end },
			{ "secret", function() Mock.ranges.Answer("position", "secret", "player") end },
		}
		on()
		for _, case in ipairs(cases) do
			healer.position = { 13, 0, 1 }
			Mock.ranges.Answer("position", nil, "party1")
			Mock.ranges.Answer("position", nil, "player")
			case[2]()
			local before = RB().stats.position[case[1]]
			Mock.ranges.ClearLog()
			Mock.Advance(0.6)
			truthy(RB().stats.position[case[1]] > before, case[1])
			truthy(asked("spell") + asked("item") > 0, case[1])
			local got = of("party1")
			eq(got[1], 10, case[1])
			eq(got[2], 15, case[1])
		end
		eq(#Mock.errors, 0)
	end)

	it("answers *missing* without the function, and the range questions answer instead", function()
		boot(function(M) setup(M); UnitPosition = nil end)
		member("healer", 13)
		party("healer")
		on()
		deepEq(of("party1"), { 10, 15 })
		truthy(RB().stats.position.missing > 0)
	end)

	it("lets no coordinate or distance out: no result, event or debug line", function()
		member("healer", 13, { position = { 137.25, 4242.5, 1 } })
		Mock.units.Get("player").position = { 130.25, 4230.5, 1 }
		Mock.group.Set({ members = { "healer" } })
		local heard = {}
		Mock.ns.Bus.On("GROUP_RANGE_UPDATED", function(...) heard[#heard + 1] = { ... } end)
		on()
		truthy(#heard > 0)
		for _, args in ipairs(heard) do truthy(#args <= 1) end
		local text = table.concat(G().DebugLines(), "\n") .. table.concat(RB().DebugLines(), "\n")
		for _, secret in ipairs({ "137", "4242", "4230", "130.25", "13.9" }) do
			falsy(text:find(secret, 1, true), secret)
		end
	end)
end)

describe("the friendly questions (SPEC-11 §12.3)", function()
	before_boot(function(M)
		setup(M)
		M.features.featuretoggles = false      -- the hostile bands are asked with the panel's setting off
		M.instance.Set({ type = "party" })
		M.ranges.Learn(133, { min = 0, max = 35, harmful = true, helpful = false })
	end)

	it("are the helpful spells and the friend items, never a harmful spell", function()
		member("healer", 33)
		party("healer")
		on()
		eq(RB().FriendSpells(), true)
		deepEq(of("party1"), { 30, 35 })
		for _, q in ipairs(RB().friendly) do ne(q.id, 133) end
		local spell, item, interact = RB().FriendCounts()
		eq(spell, 1)
		truthy(item >= 7)
		truthy(interact >= 1)
	end)

	it("leave the hostile band as it was", function()
		Mock.units.Add("orc", { hostile = true, distance = 33 })
		Mock.units.SetToken("target", "orc")
		member("healer", 33)
		party("healer")
		local before = { RB().Band("target") }
		on()
		deepEq({ RB().Band("target") }, before)
		for _, q in ipairs(RB().questions) do ne(q.id, HEAL) end
	end)

	it("ask at most 12 calls a band, the position's two included", function()
		boot(function(M)
			setup(M)
			M.ranges.Item(15826, 5)
			for i = 1, 20 do M.ranges.Learn(3000 + i, { min = 0, max = 45 + i * 3, harmful = false, helpful = true }) end
		end)
		member("healer", 500, { position = { 1, 0, 2 } })   -- another map: two position calls, then the questions
		party("healer")
		on()
		Mock.ranges.ClearLog()
		Mock.ranges.positions = {}
		RB().Band("party1", true)
		truthy(#Mock.ranges.log + #Mock.ranges.positions <= RB().ASK, #Mock.ranges.log .. " + " .. #Mock.ranges.positions)
	end)

	it("in combat are the spells alone: no item and no interaction reaches the game", function()
		member("healer", 33)
		party("healer")
		on()
		Mock.combat.Enter()
		Mock.ranges.ClearLog()
		Mock.Advance(1.2)
		truthy(asked("spell") > 0)
		eq(asked("item"), 0)
		eq(asked("interact"), 0)
		eq(#Mock.ranges.inCombat, 0)
		deepEq(of("party1"), { 0, 40 })
		Mock.combat.Leave()
		Mock.Advance(1.2)
		deepEq(of("party1"), { 30, 35 })
		eq(#Mock.ranges.inCombat, 0)
	end)

	it("never change the capability `ranges`, which the hostiles prove", function()
		local before = Mock.ns.Compat.Capability("ranges")
		member("healer", 33)
		party("healer")
		on()
		eq(Mock.ns.Compat.Capability("ranges"), before)
	end)
end)

describe("no helpful spell (GD-03)", function()
	before_boot(function(M)
		M.before21 = true
		M.features = { vigilwarden = true, rangebands = true, groupdistance = true }
		for _, row in ipairs(FRIEND) do M.ranges.Item(row[1], row[2]) end
		M.instance.Set({ type = "party" })
	end)

	it("shows nothing in combat in an instance, and bands again out of it", function()
		member("healer", 13)
		party("healer")
		frames().Party({ "party1" })
		on()
		eq(RB().FriendSpells(), false)
		truthy(labelText(1))
		Mock.combat.Enter()
		Mock.Advance(1.2)
		eq(G().Reason(), "no-spells")
		isNil(labelText(1))
		eq(#Mock.ranges.inCombat, 0)
		Mock.combat.Leave()
		Mock.Advance(2.2)
		isNil(G().Reason())
		truthy(labelText(1))
	end)

	it("keeps the position's band in combat in the open world", function()
		boot(function(M)
			M.before21 = true
			M.features = { vigilwarden = true, rangebands = true, groupdistance = true }
			M.instance.Set(nil)
		end)
		member("healer", 13)
		party("healer")
		on()
		Mock.combat.Enter()
		Mock.Advance(1.2)
		isNil(G().Reason())
		deepEq(of("party1"), { 10, 15 })
	end)

	it("hides only the member whose position does not answer", function()
		boot(function(M)
			M.before21 = true
			M.features = { vigilwarden = true, rangebands = true, groupdistance = true }
			M.instance.Set(nil)
		end)
		member("healer", 13)
		member("tank", 13, { position = { 13, 0, 9 } })
		party("healer", "tank")
		frames().Party({ "party1", "party2" })
		on()
		Mock.combat.Enter()
		Mock.Advance(1.2)
		deepEq(of("party2"), { nil, nil, "no-spells" })
		truthy(labelText(1))
		isNil(labelText(2))
	end)
end)

describe("who (SPEC-11 §12.3, §12.5)", function()
	before_boot(setup)

	it("is shown to a healer and a tank, and to a role the game does not tell", function()
		for _, role in ipairs({ "HEALER", "TANK", "NONE" }) do
			boot(function(M) setup(M); M.player.role = role end)
			member("friend", 13)
			party("friend")
			on()
			isNil(G().Reason(), role)
			deepEq(of("party1"), { 10, 15 }, role)
		end
	end)

	it("is not shown to a damage dealer until they ask for it", function()
		boot(function(M) setup(M); M.player.role = "DAMAGER" end)
		member("friend", 13)
		party("friend")
		Mock.ranges.ClearLog()
		Mock.ranges.positions = {}
		on()
		eq(G().Reason(), "role")
		eq(#Mock.ranges.positions, 0)
		set("group.dps", true)
		Mock.Advance(1.2)
		isNil(G().Reason())
		deepEq(of("party1"), { 10, 15 })
		set("group.dps", false)
		Mock.Advance(1.2)
		eq(G().Reason(), "role")
	end)

	it("is nobody alone, and starts when a group does", function()
		on()
		eq(G().Reason(), "solo")
		falsy(Mock.ns.Scheduler.IsRunning(G().TICK))
		member("friend", 13)
		party("friend")
		Mock.Advance(1.2)
		isNil(G().Reason())
		Mock.group.Leave()
		Mock.Advance(1.2)
		eq(G().Reason(), "solo")
		falsy(Mock.ns.Scheduler.IsRunning(G().TICK))
		falsy(Mock.ns.Scheduler.IsRunning(labels().TICK))
	end)

	it("skips the player and a disconnected member, not a dead one", function()
		member("friend", 13, { connected = false })
		member("ghost", 13, { dead = true })
		party("friend", "ghost")
		on()
		deepEq(of("party1"), { nil, nil, "offline" })
		deepEq(of("party2"), { 10, 15 })
		deepEq(of("player"), { nil, nil, "none" })
		falsy(positioned("party1"))
	end)

	it("leaves out the player's own raidN, and reads 39 others, 8 a step", function()
		local keys = {}
		for i = 1, 39 do
			keys[i] = "m" .. i
			member(keys[i], 13)
		end
		me()
		Mock.group.Set({ raid = true, members = keys })
		on()
		Mock.Advance(2.5)
		for i = 1, 39 do deepEq(of("raid" .. i), { 10, 15 }, "raid" .. i) end
		deepEq(of("raid40"), { nil, nil, "none" })
		eq(G().MEMBERS, 8)
		local before = G().stats.asked
		G().Step()
		eq(G().stats.asked - before, 8)
	end)

	it("says a band older than 4 seconds is unknown", function()
		member("friend", 13)
		party("friend")
		on()
		Mock.ns.Scheduler.Stop(G().TICK)
		Mock.Advance(4.5)
		local count = G().MEMBERS
		G().MEMBERS = 0
		G().Step()
		G().MEMBERS = count
		deepEq(of("party1"), { nil, nil, "stale" })
	end)

	it("drops every band at the start and the end of a fight", function()
		member("friend", 13)
		party("friend")
		on()
		local heard = 0
		Mock.ns.Bus.On("GROUP_RANGE_UPDATED", function() heard = heard + 1 end)
		Mock.combat.Enter()
		truthy(heard > 0)
		deepEq(of("party1"), { nil, nil, "pending" })
		Mock.Advance(1.2)
		truthy(of("party1")[1])
		Mock.combat.Leave()
		deepEq(of("party1"), { nil, nil, "pending" })
	end)

	it("reads nothing in the demo", function()
		member("friend", 13)
		party("friend")
		on()
		truthy(Mock.ns.Demo.Start())
		eq(G().Reason(), "off")
		Mock.ns.Demo.Stop()
		Mock.Advance(1.2)
		isNil(G().Reason())
	end)

	it("says nothing on the Bus while nothing changes", function()
		member("friend", 13)
		party("friend")
		on()
		local heard = 0
		Mock.ns.Bus.On("GROUP_RANGE_UPDATED", function() heard = heard + 1 end)
		Mock.Advance(3)
		eq(heard, 0)
	end)
end)

describe("the labels (SPEC-11 §12.4)", function()
	before_boot(setup)

	it("sit over the bottom of the copied frame, in the power bar when it is read (the default place)", function()
		member("healer", 13)
		member("rogue", 3)
		party("healer", "rogue")
		frames().Party({ "party1", "party2" }, true)
		on()
		local text, label = labelText(1)
		eq(text, RB().Text(10, 15))
		local point, relative, relativePoint, x, y = label:GetPoint(1)
		eq(point, "BOTTOMRIGHT")
		eq(relative, labels().frame)
		eq(relativePoint, "BOTTOMLEFT")
		eq(x, 20 + 72 - 4)
		eq(y, 600 + 1)   -- the bar is 8 high, one point in: the label is as tall as it
		eq(label:GetHeight(), 8)
		falsy(label:IsMouseEnabled())
		falsy(labels().frame:IsMouseEnabled())
		eq(labelText(2), RB().Text(0, 5))
		eq(#frames().log, 0, table.concat(frames().log, "; "))
	end)

	it("says ? when there is no band, and no number", function()
		member("healer", 13, { distance = 13, position = { 13, 0, 9 } })
		Mock.ranges.Answer("spell", "nil")
		Mock.ranges.Answer("item", "nil")
		Mock.ranges.Answer("interact", "nil")
		party("healer")
		frames().Party({ "party1" })
		on()
		eq(labelText(1), L().VIGIL_GROUP_UNKNOWN)
		eq(L().VIGIL_GROUP_UNKNOWN, "?")
	end)

	it("puts no label on a frame too small, or on the player's own", function()
		member("healer", 13)
		party("healer")
		frames().Add("CompactPartyFrameMember1", { unit = "player", left = 20, bottom = 600, width = 72, height = 36 })
		frames().Add("CompactPartyFrameMember2", { unit = "party1", left = 20, bottom = 560, width = 59, height = 36 })
		frames().Add("CompactPartyFrameMember3", { unit = "party1", left = 20, bottom = 520, width = 72, height = 23 })
		on()
		for i = 1, 3 do isNil(labelText(i), "frame " .. i) end
		frames().Get("CompactPartyFrameMember2").width = 60
		frames().Get("CompactPartyFrameMember3").height = 24
		Mock.Advance(2.2)
		truthy(labelText(2))
		truthy(labelText(3))
	end)

	it("reads the classic party frames too, and leaves the heatmap's numbers alone", function()
		member("healer", 13)
		party("healer")
		frames().Classic({ "party1" })
		on()
		truthy(labelText(1))
		eq(Mock.ns.Compat.RaidFrames.memberStats.member, 1)
		eq(Mock.ns.Compat.RaidFrames.stats.collects, 0)
		eq(#frames().log, 0, table.concat(frames().log, "; "))
	end)

	it("hides every label after a roster change in combat, until it ends", function()
		member("healer", 13)
		member("rogue", 3)
		party("healer", "rogue")
		frames().Party({ "party1", "party2" })
		on()
		Mock.combat.Enter()
		Mock.Advance(1.2)
		truthy(labelText(1))
		Mock.group.Set({ members = { "rogue", "healer" } })
		Mock.Advance(1.2)
		isNil(labelText(1))
		isNil(labelText(2))
		Mock.combat.Leave()
		Mock.Advance(2.2)
		truthy(labelText(1))
		eq(#frames().log, 0, table.concat(frames().log, "; "))
	end)

	it("does not read the frames in combat", function()
		member("healer", 13)
		party("healer")
		frames().Party({ "party1" })
		on()
		Mock.combat.Enter()
		local collects = Mock.ns.Compat.RaidFrames.memberStats.collects
		Mock.Advance(6)
		eq(Mock.ns.Compat.RaidFrames.memberStats.collects, collects)
	end)

	it("copies them again when they move", function()
		member("healer", 13)
		party("healer")
		frames().Party({ "party1" })
		on()
		frames().Get("CompactPartyFrameMember1").left = 200
		Mock.Advance(2.2)
		local _, label = labelText(1)
		eq(select(4, label:GetPoint(1)), 200 + 72 - 4)
	end)

	it("changes nothing the second time the same bands are drawn", function()
		member("healer", 13)
		party("healer")
		frames().Party({ "party1" })
		on()
		local draws = labels().stats.draws
		labels().Paint()
		labels().Paint()
		eq(labels().stats.draws, draws)
	end)
end)

-- The place of the labels (the setting `settings.vigil.group.place`, SPEC-11 §12.4).
describe("where the labels go (SPEC-11 §12.4)", function()
	before_boot(setup)

	local PLACE = "group.place"
	local function theme() return Mock.ns.Theme end
	local function child(i)
		local children = { labels().frame:GetChildren() }
		return children[i]
	end
	local function parts(label)
		local text, fill
		for _, region in ipairs({ label:GetRegions() }) do
			if region:GetObjectType() == "FontString" then text = region else fill = region end
		end
		return text, fill
	end
	local function point(i)
		local p, _, _, x, y = child(i):GetPoint(1)
		return p, x, y
	end
	local function overlap(a, b)
		return a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4]
	end
	local function boxOf(label)
		local p, _, _, x, y = label:GetPoint(1)
		local w, h = label:GetWidth(), label:GetHeight()
		if p == "BOTTOMRIGHT" then return { x - w, y, x, y + h } end
		return { x - w, y - h, x, y }   -- TOPRIGHT
	end
	local function one(units, add)
		local keys = {}
		for i, unit in ipairs(units) do
			keys[i] = unit
			member(unit, 3 + i)
		end
		party(unpack(keys))
		add()
		on()
	end

	it("defaults to the power bar, and takes only the three places", function()
		eq(config():Get("account.settings.vigil." .. PLACE), "bar")
		eq(config().VIGIL_DEFAULTS.group.place, "bar")
		for _, place in ipairs({ "below", "corner", "bar" }) do truthy(config():Set("account.settings.vigil." .. PLACE, place), place) end
		for _, bad in ipairs({ "top", "", 1, true, "BAR" }) do
			falsy(config():Set("account.settings.vigil." .. PLACE, bad), tostring(bad))
		end
		eq(config():Get("account.settings.vigil." .. PLACE), "bar")
	end)

	it("bar: the text alone, white with the black outline, no box, centred in a bar that is read", function()
		one({ "party1" }, function() frames().Party({ "party1" }) frames().Bar("CompactPartyFrameMember1", { height = 20 }) end)
		local label = child(1)
		local text, fill = parts(label)
		falsy(fill:IsShown())
		eq(text:GetFontObject(), theme().Font("SmallOutline"))
		eq(select(3, theme().Font("SmallOutline"):GetFont()), "OUTLINE")
		deepEq({ text:GetTextColor() }, { 1, 1, 1, 1 })
		eq(label:GetWidth(), text:GetStringWidth())   -- no padding: the text alone
		local p, x, y = point(1)
		eq(p, "BOTTOMRIGHT")
		eq(x, 20 + 72 - 4)
		eq(label:GetHeight(), 14)                         -- never taller than the label, nor than the bar (20 here)
		eq(y, 601 + (20 - 14) / 2)                        -- centred in the bar
		falsy(label:IsMouseEnabled())
		eq(Mock.ns.Compat.RaidFrames.memberStats.bars, 1)
		eq(Mock.ns.Compat.RaidFrames.memberStats.strips, 0)
		eq(#frames().log, 0, table.concat(frames().log, "; "))
	end)

	it("bar: a bar lower than the label makes the label as low, a frame without a bar gets a strip of 8 points", function()
		one({ "party1", "party2" }, function()
			frames().Party({ "party1", "party2" })
			frames().Bar("CompactPartyFrameMember1", { height = 5 })
		end)
		eq(child(1):GetHeight(), 5)
		eq(select(3, point(1)), 601)
		eq(child(2):GetHeight(), 8)
		eq(select(3, point(2)), 564)   -- the strip is at the bottom of the frame (564), 8 high: the label is as tall
		local stats = Mock.ns.Compat.RaidFrames.memberStats
		eq(stats.bars, 1); eq(stats.strips, 1)
	end)

	it("bar: the strip is scaled as the frame is", function()
		one({ "party1" }, function()
			frames().Add("CompactPartyFrameMember1", { unit = "party1", left = 20, bottom = 600, width = 72, height = 36, scale = 1.5 })
		end)
		-- in UIParent's coordinates the frame is 108 x 54 and its strip 12 high
		eq(child(1):GetHeight(), 12)
		local _, x, y = point(1)
		eq(x, 20 * 1.5 + 108 - 4)
		eq(y, 600 * 1.5)
	end)

	it("bar: a bar that is hidden, secret, failing, outside its frame or of no size is no bar", function()
		local cases = {
			hidden = { visible = false }, secret = { mode = "secret" }, failing = { mode = "error" },
			outside = { bottom = 700 }, huge = { height = 40, bottom = 600 }, empty = { width = 0 },
		}
		for name, def in pairs(cases) do
			boot(setup)
			one({ "party1" }, function()
				frames().Party({ "party1" })
				frames().Bar("CompactPartyFrameMember1", def)
			end)
			local stats = Mock.ns.Compat.RaidFrames.memberStats
			eq(stats.bars, 0, name); eq(stats.strips, 1, name)
			eq(child(1):GetHeight(), 8, name)
			eq(select(3, point(1)), 600, name)
			eq(#Mock.errors, 0, name)
			eq(#frames().log, 0, name .. ": " .. table.concat(frames().log, "; "))
		end
	end)

	it("bar: a power bar field that is secret or no frame is no bar either", function()
		one({ "party1" }, function()
			frames().Party({ "party1" })
			rawset(_G.CompactPartyFrameMember1, "powerBar", Mock.Secret("table"))
		end)
		eq(Mock.ns.Compat.RaidFrames.memberStats.strips, 1)
		Mock.ns.Compat.RaidFrames.Collect({}, true)
		rawset(_G.CompactPartyFrameMember1, "powerBar", "text")
		Mock.ns.Compat.RaidFrames.Collect({}, true)
		eq(Mock.ns.Compat.RaidFrames.memberStats.strips, 1)
		eq(Mock.ns.Compat.RaidFrames.memberStats.bars, 0)
	end)

	it("bar: reads the mana bar of a classic party frame", function()
		one({ "party1" }, function() frames().Classic({ "party1" }, true) end)
		local stats = Mock.ns.Compat.RaidFrames.memberStats
		eq(stats.bars, 1)
		eq(child(1):GetHeight(), 7)
		eq(select(3, point(1)), 501)
		eq(#frames().log, 0, table.concat(frames().log, "; "))
	end)

	it("reads the bars only for the labels: the heatmap's collect has none and costs what it did", function()
		one({ "party1" }, function() frames().Party({ "party1" }, true) end)
		local out = {}
		local count = Mock.ns.Compat.RaidFrames.Collect(out)
		eq(count, 1)
		isNil(out[1].barBottom); isNil(out[1].barHeight); isNil(out[1].scale)
		local stats = Mock.ns.Compat.RaidFrames.stats
		isNil(stats.bars); isNil(stats.strips)
	end)

	it("reads nothing new in combat, and a bar that goes away comes back as the strip", function()
		one({ "party1" }, function() frames().Party({ "party1" }, true) end)
		eq(child(1):GetHeight(), 8)
		Mock.combat.Enter()
		local collects = Mock.ns.Compat.RaidFrames.memberStats.collects
		Mock.Advance(6)
		eq(Mock.ns.Compat.RaidFrames.memberStats.collects, collects)
		Mock.combat.Leave()
		frames().Get("CompactPartyFrameMember1.powerBar").visible = false
		Mock.Advance(2.2)
		eq(Mock.ns.Compat.RaidFrames.memberStats.strips, 1)
		eq(select(3, point(1)), 600)
	end)

	it("below: the small dark label under the frame, right-aligned, covering nothing", function()
		set(PLACE, "below")
		one({ "party1" }, function()
			frames().Add("CompactPartyFrameMember1", { unit = "party1", left = 20, bottom = 600, width = 72, height = 36 })
		end)
		local label = child(1)
		local text, fill = parts(label)
		truthy(fill:IsShown())
		eq(text:GetFontObject(), theme().Font("Small"))
		local p, x, y = point(1)
		eq(p, "TOPRIGHT"); eq(x, 20 + 72 - 2); eq(y, 600)
		eq(label:GetHeight(), 14)
		eq(label:GetWidth(), text:GetStringWidth() + 8)
		local r, g, b = text:GetTextColor()
		local tr, tg, tb = theme().Color("text-1")
		deepEq({ r, g, b }, { tr, tg, tb })
	end)

	it("below: a frame directly under makes that label a bar label, per label", function()
		set(PLACE, "below")
		one({ "party1", "party2", "party3" }, function()
			-- party1 has 20 points of space under it, party2 touches party3, party3 has the screen's floor
			frames().Add("CompactPartyFrameMember1", { unit = "party1", left = 20, bottom = 600, width = 72, height = 36 })
			frames().Add("CompactPartyFrameMember2", { unit = "party2", left = 20, bottom = 544, width = 72, height = 36 })
			frames().Add("CompactPartyFrameMember3", { unit = "party3", left = 20, bottom = 508, width = 72, height = 36 })
		end)
		eq(point(1), "TOPRIGHT")                     -- 20 free points under it
		local text2, fill2 = parts(child(2))
		eq(point(2), "BOTTOMRIGHT")                  -- party3 lies right under it
		falsy(fill2:IsShown())
		eq(text2:GetFontObject(), theme().Font("SmallOutline"))
		eq(point(3), "TOPRIGHT")                     -- nothing under it
	end)

	it("below: a frame on the next column does not count, and the bottom of the screen does", function()
		set(PLACE, "below")
		one({ "party1", "party2", "party3" }, function()
			frames().Raid({ "party1", "party2", "party3" })
			frames().Add("CompactRaidFrame3", { unit = "party3", left = 20 + 74, bottom = 100, width = 72, height = 30 })
			frames().Add("CompactRaidFrame1", { unit = "party1", left = 20, bottom = 100, width = 72, height = 30 })
			frames().Add("CompactRaidFrame2", { unit = "party2", left = 20, bottom = 10, width = 72, height = 30 })
		end)
		eq(point(1), "TOPRIGHT")      -- the frame beside it is not under it; 86 points of air
		eq(point(2), "BOTTOMRIGHT")   -- 10 points from the screen's bottom edge: no room for 14
		eq(point(3), "TOPRIGHT")
	end)

	it("below: a raid in columns keeps the label under the last frame of each column only when it is free", function()
		set(PLACE, "below")
		me()
		local keys = {}
		for i = 1, 10 do keys[i] = "m" .. i; member(keys[i], 4 + i) end
		Mock.group.Set({ raid = true, members = keys })
		frames().Raid(keys)   -- two columns of five frames, one on top of the next
		on()
		local below, bar = 0, 0
		for i = 1, 10 do
			local p = point(i)
			if p == "TOPRIGHT" then below = below + 1 else bar = bar + 1 end
		end
		eq(below, 2)   -- the last frame of each of the two columns
		eq(bar, 8)
	end)

	it("corner: the small dark label inside the top right corner, under the heatmap's badge", function()
		set(PLACE, "corner")
		one({ "party1" }, function()
			frames().Add("CompactPartyFrameMember1", { unit = "party1", left = 20, bottom = 600, width = 60, height = 24 })
		end)
		local label = child(1)
		local _, fill = parts(label)
		truthy(fill:IsShown())
		local p, x, y = point(1)
		eq(p, "TOPRIGHT"); eq(x, 20 + 60 - 2); eq(y, 600 + 24 - labels().CORNER_DROP)
		eq(label:GetHeight(), 14)
		-- the narrowest frame with a label: the badge of the heatmap's mark is centred on the frame's top edge, the label
		-- starts under it
		local Widgets = Mock.ns.Widgets
		local top = 600 + 24
		local badge = { 20 + 30 - 200, top - Widgets.BADGE_HEIGHT_SMALL / 2, 20 + 30 + 200, top + Widgets.BADGE_HEIGHT_SMALL / 2 }
		falsy(overlap(boxOf(label), badge), "the label gives way to the badge, whatever its width")
		truthy(top - labels().CORNER_DROP - 14 >= 600, "inside the frame")
	end)

	it("changes at once out of combat, and in combat on the positions already copied", function()
		one({ "party1" }, function() frames().Party({ "party1" }, true) end)
		local collects = Mock.ns.Compat.RaidFrames.memberStats.collects
		eq(point(1), "BOTTOMRIGHT")
		set(PLACE, "corner")
		eq(point(1), "TOPRIGHT")
		eq(select(3, point(1)), 600 + 36 - 7)
		set(PLACE, "below")
		eq(select(3, point(1)), 600)
		eq(Mock.ns.Compat.RaidFrames.memberStats.collects, collects, "no new read")
		Mock.combat.Enter()
		Mock.Advance(1.2)
		set(PLACE, "bar")
		eq(point(1), "BOTTOMRIGHT")
		eq(select(3, point(1)), 601)
		eq(Mock.ns.Compat.RaidFrames.memberStats.collects, collects, "none in combat")
		set(PLACE, "corner")
		eq(point(1), "TOPRIGHT")
		eq(#frames().log, 0, table.concat(frames().log, "; "))
		eq(#Mock.errors, 0)
	end)

	it("keeps the text of the label and its colours when it moves between the places", function()
		one({ "party1" }, function() frames().Party({ "party1" }, true) end)
		local text = parts(child(1))
		local said = text:GetText()
		for _, place in ipairs({ "corner", "bar", "below", "bar" }) do
			set(PLACE, place)
			eq(text:GetText(), said, place)
		end
		set(PLACE, "corner")
		local r, g, b = text:GetTextColor()
		local tr, tg, tb = theme().Color("text-1")
		deepEq({ r, g, b }, { tr, tg, tb })
		set(PLACE, "bar")
		deepEq({ text:GetTextColor() }, { 1, 1, 1, 1 })
		-- a theme change repaints a white label white
		theme().Apply("aurora")
		deepEq({ text:GetTextColor() }, { 1, 1, 1, 1 })
	end)

	it("goes back to the power bar with Reset settings", function()
		one({ "party1" }, function() frames().Party({ "party1" }, true) end)
		set(PLACE, "corner")
		eq(point(1), "TOPRIGHT")
		truthy(config():ResetSettings())
		eq(config():Get("account.settings.vigil." .. PLACE), "bar")
	end)

	it("says the place and the bars read and the strips used in /atw debug, never a name", function()
		member("healer", 13, { name = "Sela-Brightwater-Duskmere" })
		party("healer")
		frames().Party({ "party1" }, true)
		on()
		local text = table.concat(labels().DebugLines(), "\n")
		truthy(text:find("place bar; power bars read 1, fixed strips 0", 1, true), text)
		falsy(text:find("Sela", 1, true))
		frames().Get("CompactPartyFrameMember1.powerBar").mode = "error"
		Mock.Advance(2.2)
		text = table.concat(labels().DebugLines(), "\n")
		truthy(text:find("power bars read 0, fixed strips 1", 1, true), text)
	end)

	it("costs about the same as before: a copy of 40 frames and a change of place", function()
		boot(function(M) setup(M); M.ranges.quiet = true end)
		local keys = {}
		for i = 1, 39 do keys[i] = "m" .. i; member(keys[i], 5 + i) end
		me()
		Mock.group.Set({ raid = true, members = keys })
		frames().Raid(keys, false, true)
		on()
		Mock.Advance(2.5)
		set(PLACE, "below")
		for _ = 1, 3 do labels().Arrange() end
		local cost = T.instructions(labels().Arrange)
		T.log(("arrange 40 labels below: %d instructions"):format(cost))
		truthy(cost <= 25900, "instructions: " .. cost)   -- M28.3: 30 000; main 19 000 -> now 14 900
		set(PLACE, "bar")
		for _ = 1, 3 do labels().Arrange() end
		cost = T.instructions(labels().Arrange)
		T.log(("arrange 40 labels in the bar: %d instructions"):format(cost))
		truthy(cost <= 7900, "instructions: " .. cost)   -- M28.3: 12 000; main 6 100 -> now 2 000
	end)
end)

describe("the card (SPEC-11 §12.5)", function()
	before_boot(setup)

	local function open()
		Mock.ns.Window:OpenPage("settings")
		local view = Mock.ns.SettingsWindow.View()
		view:Refresh()
		return view.settings, view
	end

	it("says where the band comes from, and what combat leaves of it", function()
		local f, view = open()
		truthy(f.vigilGroup)
		eq(config():Get("account.settings.vigil.group.enabled"), false)
		eq(f.vigilGroupCombat:GetText(), L().VIGIL_GROUP_COMBAT)
		falsy(f.vigilGroupFrames:IsShown())
		truthy(f.vigilGroup.control:IsEnabled())
		falsy(f.vigilGroupDps.control:IsEnabled())
		truthy(Mock.ns.Settings.IsOff(f.vigilGroupPlace.control))
		set("group.enabled", true)
		view:Refresh()
		truthy(f.vigilGroupDps.control:IsEnabled())
		falsy(Mock.ns.Settings.IsOff(f.vigilGroupPlace.control))
		eq(#Mock.errors, 0)
	end)

	it("chooses where the labels go: three places, in the words of the language, the power bar first", function()
		local f, view = open()
		set("group.enabled", true)
		view:Refresh()
		eq(f.vigilGroupPlace.control:Active(), "bar")
		eq(L().VIGIL_GROUP_PLACE_BAR, "In the power bar")
		eq(L().VIGIL_GROUP_PLACE_BELOW, "Below the frame")
		eq(L().VIGIL_GROUP_PLACE_CORNER, "Top right")
		f.vigilGroupPlace.control:Select("below")
		eq(config():Get("account.settings.vigil.group.place"), "below")
		f.vigilGroupPlace.control:Select("corner")
		eq(config():Get("account.settings.vigil.group.place"), "corner")
		set("group.place", "bar")
		view:Refresh()
		eq(f.vigilGroupPlace.control:Active(), "bar")
		set("group.enabled", false)
		view:Refresh()
		truthy(Mock.ns.Settings.IsOff(f.vigilGroupPlace.control))
		eq(#Mock.errors, 0)
	end)

	it("says when a character has nothing to ask in combat, and when the frames cannot be read", function()
		boot(function(M) setup(M); M.ranges.Forget(HEAL) end)
		member("healer", 13)
		party("healer")
		on()
		local f = open()
		eq(f.vigilGroupCombat:GetText(), L().VIGIL_GROUP_NO_SPELLS)
		truthy(f.vigilGroupFrames:IsShown(), "no frame exists in the mock until a test makes one")
		eq(f.vigilGroupFrames:GetText(), L().VIGIL_GROUP_NO_FRAMES)
	end)

	it("is not there with the switch off", function()
		boot(function(M) setup(M); M.features.groupdistance = false end)
		local f = open()
		isNil(f.vigilGroup)
		isNil(f.vigilGroupDps)
		isNil(f.vigilGroupPlace)
	end)
end)

describe("diagnostics and cost (SPEC-11 §12.3)", function()
	before_boot(setup)

	it("counts in the Group range section, without a name or a token", function()
		member("healer", 13, { name = "Sela-Brightwater-Duskmere" })
		party("healer")
		on()
		local text = table.concat(G().DebugLines(), "\n")
		truthy(text:find("Group range: on · reading · members 1 · bands 1", 1, true), text)
		falsy(text:find("Sela", 1, true))
		falsy(text:find("party1", 1, true))
	end)

	it("a step of 8 members costs at most 70 000 instructions and allocates nothing after the warm-up", function()
		boot(function(M) setup(M); M.ranges.quiet = true end)
		local keys = {}
		for i = 1, 39 do
			keys[i] = "m" .. i
			member(keys[i], 500, { position = { 500, 0, 9 } })   -- the worst: every question, none answers in range
		end
		me()
		Mock.group.Set({ raid = true, members = keys })
		on()
		Mock.Advance(2.5)
		Mock.ns.Scheduler.Stop(G().TICK)
		-- the client's answers constant, as for the monitor: what is measured is the addon
		local far = true   -- another map than the player's: the position answers and the questions follow
		UnitPosition = function(unit)
			if unit == "player" then return 0, 0, 0, 1 end
			if far then return 500, 0, 0, 9 end
			return 13, 0, 0, 1
		end
		UnitExists = function() return true end
		UnitIsConnected = function() return true end
		UnitAffectingCombat = function() return false end
		C_Spell.IsSpellInRange = function() return false end
		C_Item.IsItemInRange = function() return false end
		CheckInteractDistance = function() return false end
		for _ = 1, 5 do G().Step() end
		local cost = T.instructions(G().Step)
		T.log(("one step, 8 members, every question: %d instructions"):format(cost))
		truthy(cost <= 42000, "instructions: " .. cost)   -- M28.3: 70 000; main 61 800 -> now 33 800
		far = false
		for _ = 1, 5 do G().Step() end
		cost = T.instructions(G().Step)
		T.log(("one step, 8 members, positions: %d instructions"):format(cost))
		truthy(cost <= 61700, "instructions: " .. cost)   -- M28.3: 70 000; main 17 700 -> now 9 400
		far = true
		for _ = 1, 6 do G().Step() end
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			G().Step()
			local before = collectgarbage("count")
			for _ = 1, 50 do G().Step() end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		truthy(grown * 1024 / 50 <= 48, "bytes a step: " .. grown * 1024 / 50)
	end)

	it("40 raid members' labels drawn cost little, and 8 that change at most 20 000 instructions", function()
		boot(function(M) setup(M); M.ranges.quiet = true end)
		local keys, units = {}, {}
		for i = 1, 39 do
			keys[i] = "m" .. i
			member(keys[i], 13)
			units[i] = "raid" .. i
		end
		me()
		Mock.group.Set({ raid = true, members = keys })
		frames().Raid(units, true)
		on()
		Mock.Advance(3)
		truthy(labelText(39))
		Mock.ns.Scheduler.Stop(labels().TICK)
		local idle = T.instructions(labels().Paint)
		-- the labels do not hear the data while 8 bands change, so that the draw is measured by itself
		Mock.ns.Bus.Off("GROUP_RANGE_UPDATED", labels().Paint)
		for i = 1, 8 do Mock.units.Get(keys[i]).position = { 27, 0, 1 }; Mock.units.Get(keys[i]).distance = 27 end
		for _ = 1, 5 do G().Step() end
		local draws = labels().stats.draws
		local changed = T.instructions(labels().Paint)
		eq(labels().stats.draws - draws, 8)
		T.log(("40 labels: paint %d instructions unchanged, %d after a step"):format(idle, changed))
		truthy(changed <= 12400, "instructions: " .. changed)   -- M28.3: 20 000; main 11 700 -> now 4 100
	end)
end)
