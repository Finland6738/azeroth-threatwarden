-- Records the fixtures on the code of v1.1.0: three fights of invented characters (names <name>-<surname>-<realm>),
-- some settings and one profile changed, a logout. Run by tools/make_fixtures.py inside an export of the tag, never
-- as a test of this repository. Each result is logged between the bytes 1, 2 and 3.
local env = getfenv(1)
local C   -- common.lua, loaded inside the test: the game's loadstring is there once a client is built

local BOSS = { key = "boss", name = "Gorrak", tokens = { "target", "boss1" }, classification = "worldboss", npcID = 448 }
local ADD = { key = "add", name = "Cinder Whelp", tokens = { "nameplate2" }, npcID = 449 }

local function who(first) return first .. "-Vale-Northmoor" end

local function member(key, first, class, role) return { key = key, name = who(first), class = class, role = role } end

local function pullOf(player, party, mobs, raid)
	Mock.player.name, Mock.player.realm = who("Aldren"), "Northmoor"
	Mock.player.class, Mock.player.role = player.class, player.role
	return Fight.new{ player = player, party = party, mobs = mobs, raid = raid }
end

local function value(scaled, raw) return { raw = raw, scaled = scaled } end

-- A party of four on a boss and an add: the player climbs, takes the boss, a member dies.
local function small()
	local pull = pullOf({ class = "MAGE", role = "DAMAGER", ranged = true },
		{ member("tank", "Bram", "WARRIOR", "TANK"), member("healer", "Ilsa", "PRIEST", "HEALER"),
			member("rogue", "Korin", "ROGUE", "DAMAGER") }, { BOSS, ADD })
	pull:at(0):start():threat("boss", "tank", 1000):threat("add", "tank", 500):threat("boss", "rogue", value(20, 200))
	for second = 1, 19 do
		pull:at(second):threat("boss", "player", value(math.min(30 + second * 5, 99), 300 + second * 60))
			:threat("boss", "rogue", value(20 + second, 200 + second * 20))
	end
	pull:at(12):aggro("boss", "player"):threat("add", "healer", value(70, 350))
	pull:at(14):aggro("boss", "tank")
	pull:at(16):die("rogue")
	pull:at(20):stop()
	pull:finish()
end

-- A raid of ten on a boss and two adds, the player tanking: the boss turns away again and again.
local function large()
	local party = {}
	local classes = { "DRUID", "PRIEST", "PALADIN", "MAGE", "ROGUE", "HUNTER", "WARLOCK", "SHAMAN", "WARRIOR" }
	local names = { "Bram", "Ilsa", "Dorin", "Selwyn", "Korin", "Maela", "Tovan", "Yrsa", "Nolan" }
	for i = 1, 9 do
		local role = (i == 1 and "TANK") or (i <= 3 and "HEALER") or "DAMAGER"
		party[i] = member("r" .. i, names[i], classes[i], role)
	end
	local boss = { key = "boss3", name = "Gorrak", tokens = { "target", "boss1" }, classification = "worldboss", npcID = 448 }
	local add = { key = "add3", name = "Cinder Whelp", tokens = { "nameplate2" }, npcID = 449 }
	local whelps = { key = "add4", name = "Cinder Whelp", tokens = { "nameplate3" }, npcID = 449 }
	local pull = pullOf({ class = "WARRIOR", role = "TANK" }, party, { boss, add, whelps }, true)
	pull:at(0):start()
	pull:at(0):threat("boss3", "player", 5000):threat("add3", "r1", 3000):threat("add4", "player", 2000)
	for i = 1, 9 do
		pull:at(0):threat("boss3", "r" .. i, value(20 + i, 1000 + i * 40)):threat("add3", "r" .. i, value(10 + i, 300 + i))
			:threat("add4", "r" .. i, value(15 + i, 200 + i))
	end
	for second = 1, 69 do
		for i = 4, 9 do
			local scaled = 20 + (second * 7 + i * 13) % 90
			pull:at(second):threat("boss3", "r" .. i, value(scaled, 1000 + scaled * 40))
		end
		if second % 10 == 3 then
			local rider = "r" .. (4 + math.floor(second / 10) % 6)
			pull:at(second):threat("boss3", rider, value(130, 9000)):aggro("boss3", rider)
		end
		if second % 10 == 6 then pull:at(second):taunt("boss3", "player") end
		if second % 15 == 9 then pull:at(second):aggro("add4", "r" .. (4 + math.floor(second / 15) % 3)) end
		if second % 15 == 11 then pull:at(second):aggro("add4", "player") end
	end
	pull:at(33):die("r7")
	pull:at(51):die("add3")
	pull:at(70):stop()
	pull:finish()
end

-- A party fight cut by a logout: the fight ends while the player is away.
local function interrupted()
	local pull = pullOf({ class = "PALADIN", role = "TANK" },
		{ member("mage", "Selwyn", "MAGE", "DAMAGER"), member("healer2", "Yrsa", "SHAMAN", "HEALER") },
		{ { key = "boss2", name = "Gorrak", tokens = { "target", "boss1" }, classification = "worldboss", npcID = 448 } })
	pull:at(0):start():threat("boss2", "player", 4000):threat("boss2", "mage", value(60, 2500))
	pull:at(5):threat("boss2", "mage", value(105, 4600))
	pull:at(6):aggro("boss2", "mage")
	pull:to(9)
	Mock.Relog(30, function() pull:stop() end)
end

local function settle()
	Mock.Advance(10, 0.1)
end

local function changeSettings()
	local config = Mock.ns.Config
	for path, v in pairs({ ["monitor.rate"] = 4, ["monitor.maxUnits"] = 12, ["monitor.hideDelay"] = 6,
		["recording.maxSessions"] = 30, ["recording.notice"] = false }) do
		truthy(config:Set("account.settings." .. path, v), path)
	end
	truthy(config:SetProfileValues("healer", { ["monitor.warning"] = 65, ["monitor.danger"] = 90,
		["alerts.cooldown"] = 7 }))
	Mock.ns.Profiles.SetAuto(false)
	truthy(Mock.ns.Profiles.Switch("healer", "manual"))
end

before_boot(function(M) M.shipped = true end)

describe("the fixtures", function()
	it("are recorded", function()
		local chunk = assert(loadstring(T.readFile("Tests/fixtures/v1_1_0/common.lua"), "@common.lua"))
		setfenv(chunk, env)
		C = chunk()
		for _, fight in ipairs({ small, large, interrupted }) do
			fight()
			settle()
		end
		changeSettings()
		settle()
		eq(#AzerothThreatwardenDB.sessions, 3, "three recordings")

		-- the saved texts of the logout, then everything from a client that only has them
		local saved = C.Logout()
		local function add(name, text) T.log("\1" .. name .. "\2" .. text .. "\3") end
		add("saved_account", saved.account .. "\n")
		add("saved_char", saved.char .. "\n")

		C.Load(saved)
		local again = C.Logout()
		add("resaved_account", again.account .. "\n")
		add("resaved_char", again.char .. "\n")

		C.Load(saved)
		for _, result in ipairs(C.Results()) do add(result.name, result.text) end

		C.Load(saved)
		add("limits", C.Limits())

		add("report_parts", C.ReportParts(saved))
		add("limits_report", C.LimitReports(saved))

		add("limits_metrics", C.LimitMetrics(saved))
		add("limits_comparison", C.Comparison(saved))

		add("limits_exports", C.LimitExports(saved))

		C.Load(saved)
		C.ResetSettings()
		local reset = C.Logout()
		add("reset_account", reset.account .. "\n")
		add("reset_char", reset.char .. "\n")
	end)
end)
