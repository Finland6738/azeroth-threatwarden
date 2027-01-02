-- WoW Forever's character names, Name-Surname-Realm (#189; ARC-13; SPEC-09 Q111): what the client answers for the
-- player is not known, so /atw debug takes out every part of the name, the surname and the realm for every shape the
-- name calls could give, and the names of the other characters stay whole wherever the addon keeps or shows them.
-- The names are invented.

before_boot(function(M) M.reports = true end)   -- the folder of the reports is loaded (ADR 0043)

local function D() return Mock.ns.Diagnostics end

-- Boots with `player` (the fields of Mock.player that say what the calls answer), records the lines and returns the
-- report.
local function report(player, lines)
	boot(function(M) for k, v in pairs(player) do M.player[k] = v end end)
	for _, line in ipairs(lines) do D().Record(line) end
	return D().Report()
end

local function without(text, ...)
	for _, name in ipairs({ ... }) do falsy(text:find(name, 1, true), name .. " is in the report") end
end

-- The report's line of the error that ends with `tail`.
local function cleaned(text, line)
	contains(text, "\n" .. line)
end

local REALM, JOINED = "Argent Dawn", "ArgentDawn"

-- Every way of writing the player: the lines recorded, and what each becomes.
local LINES = {
	{ "a: Zoë died", "a: <player> died" },
	{ "b: Ørsted died", "b: <player> died" },
	{ "c: Zoë-Ørsted died", "c: <player> died" },
	{ "d: Zoë Ørsted died", "d: <player> died" },
	{ "e: Zoë-Ørsted-ArgentDawn and Zoë-Ørsted-Argent Dawn died", "e: <player> and <player> died" },
	{ "g: Zoë Ørsted-ArgentDawn died", "g: <player> died" },
	{ "h: Zoë-Ørsted - Argent Dawn died", "h: <player> - <realm> died" },
	{ "i: died on Argent Dawn or ArgentDawn", "i: died on <realm> or <realm>" },
	{ "j: Marc-Dupré-ArgentDawn died", "j: <player> died" },
	{ "k: field 'Zoë-Ørsted-ArgentDawn' (a nil value)", "k: field '<player>' (a nil value)" },
}

local function texts()
	local lines = {}
	for i, pair in ipairs(LINES) do lines[i] = pair[1] end
	return lines
end

-- What the three name calls could answer on Forever; `lone` is false where no call names the surname at all.
local SHAPES = {
	{ "the first name only", { name = "Zoë" }, lone = false },
	{ "Name-Surname", { name = "Zoë-Ørsted" } },
	{ "Name Surname", { name = "Zoë Ørsted" } },
	{ "Name and the surname as the second return", { name = "Zoë", server = "Ørsted" } },
	{ "Name and the realm as the second return", { name = "Zoë-Ørsted", server = JOINED } },
	{ "Name-Surname-Realm", { name = "Zoë-Ørsted-ArgentDawn" } },
	{ "Name-Surname-Realm with the realm's space", { name = "Zoë-Ørsted-Argent Dawn" } },
	{ "Name and Surname-Realm", { name = "Zoë", server = "Ørsted-ArgentDawn" } },
	{ "the surname only in UnitNameUnmodified", { name = "Zoë", unmodified = { "Zoë Ørsted" } } },
	{ "the surname only in UnitFullName", { name = "Zoë", fullName = { "Zoë-Ørsted", JOINED } } },
	{ "a separator only the client knows", { name = "Zoë·Ørsted", surnameSeparator = "·" } },
	{ "a no-break space", { name = "Zoë\194\160Ørsted" } },
}

describe("a three-part name stays out of the report, whatever the client answers (#189)", function()
	for _, shape in ipairs(SHAPES) do
		it(shape[1], function()
			shape[2].realm = REALM
			local text = report(shape[2], texts())
			without(text, "Zoë", "Argent", "Marc", "Dupré")
			for _, pair in ipairs(LINES) do
				-- a surname no call names cannot be known on its own (Q111)
				if shape.lone == false and pair[1]:find("^b:") then
					cleaned(text, "b: Ørsted died")
				else
					cleaned(text, pair[2])
					without(pair[2], "Ørsted")
				end
			end
		end)
	end

	it("with a realm that has spaces, accented letters and brackets", function()
		local text = report({ name = "Élodie", server = "Brøndum", realm = "Aggra Nova (Português)" }, {
			"a: Élodie-Brøndum-AggraNova(Português) died",
			"b: Élodie Brøndum-Aggra Nova (Português) died",
			"c: Brøndum on Aggra Nova (Português), AggraNova(Português) or Aggra Nova.",
			"d: Élodie-Brøndum-AggraNova pulled",
		})
		without(text, "Élodie", "Brøndum", "Aggra", "Português")
		cleaned(text, "a: <player> died")
		cleaned(text, "b: <player> died")
		cleaned(text, "c: <player> on <realm>, <realm> or <realm>.")
		cleaned(text, "d: <player> pulled")
	end)

	it("with a surname of two words, an apostrophe or a dash of its own", function()
		local text = report({ name = "Zoë O'Mara-Lind", realm = REALM }, {
			"a: Zoë O'Mara-Lind-ArgentDawn died", "b: O'Mara and Lind and Zoë", "c: ZoëOMara?",
		})
		without(text, "O'Mara", "Lind")
		cleaned(text, "a: <player> died")
		cleaned(text, "b: <player> and <player> and <player>")
	end)

	it("from a long error before it is cut, and from another section", function()
		local text = report({ name = "Zoë-Ørsted", realm = REALM },
			{ string.rep("x", 280) .. " Zoë-Ørsted-ArgentDawn lost aggro" })
		without(text, "Zoë", "Ørst", "Argent")
		Mock.ns.Theme.applyFailures, Mock.ns.Theme.lastFailure = 1, "field 'Zoë-Ørsted-ArgentDawn' (a nil value)"
		text = D().Report()
		without(text, "Zoë", "Ørsted", "Argent")
		contains(text, "(last: field '<player>' (a nil value))")
	end)

	it("leaves the words that only begin like a part, and the lower case after a first name", function()
		local text = report({ name = "Zoë", realm = REALM }, { "a: Zoëtrope spins", "b: Zoë pulled the Boss" })
		cleaned(text, "a: Zoëtrope spins")
		cleaned(text, "b: <player> pulled the Boss")
	end)

	it("survives calls that are missing or answer secrets", function()
		boot(function(M)
			M.player.name, M.player.realm = "Zoë-Ørsted", REALM
			M.Remove("UnitFullName")
			M.Remove("UnitNameUnmodified")
			M.Remove("C_NameUtil.ReplaceSurnameSeparatorWithLinkSeparator")
			M.Remove("GetNormalizedRealmName")
		end)
		D().Record("Zoë-Ørsted-ArgentDawn died")
		without(D().Report(), "Zoë", "Ørsted", "Argent")
		boot(function(M)
			M.player.name, M.player.realm = "Zoë-Ørsted", REALM
			M.player.fullName = { Mock.Secret("string"), Mock.Secret("string") }
		end)
		D().Record("Zoë-Ørsted-ArgentDawn died")
		without(D().Report(), "Zoë", "Ørsted", "Argent")
		eq(#Mock.errors, 0)
	end)

	it("never asks for the names again while a failing name call's error is cleaned", function()
		local calls = 0
		boot(function(M)
			M.player.name, M.player.realm = "Zoë-Ørsted", REALM
			local fail = function() calls = calls + 1 error(string.rep("long ", 60)) end
			UnitFullName, UnitNameUnmodified, GetNormalizedRealmName = fail, fail, fail
		end)
		calls = 0
		D().Record("Zoë-Ørsted-ArgentDawn died " .. string.rep("x", 200))
		eq(calls, 3, "each failing call once")
		without(D().Report(), "Zoë", "Ørsted", "Argent")
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The other characters: a name that comes in one piece stays whole
---------------------------------------------------------------------------------------------------------------------
local FIRST, SECOND = "Anna-Ørsted-Argent Dawn", "Anna-Brøndum-Argent Dawn"

describe("another character's three-part name is kept whole (#189)", function()
	before_boot(function(M) M.features = { monitor = true, alerts = true, coach = true, recording = true, export = true, plates = true } end)

	it("in the recording and the export, never cut at its first dash", function()
		local pull = Fight.new{
			player = { name = "Zoë-Ørsted", class = "MAGE", role = "DAMAGER", ranged = true },
			party = { { key = "one", name = FIRST, role = "TANK" }, { key = "two", name = SECOND } },
			mobs = { { key = "boss", tokens = { "target" } } },
		}
		pull:at(0):start():threat("boss", "one", 1000):threat("boss", "two", 500):threat("boss", "player", 400)
		pull:at(10):stop()
		pull:finish()
		Mock.Advance(20)
		local s = AzerothThreatwardenDB.sessions[#AzerothThreatwardenDB.sessions]
		notNil(s, "recorded")
		local at = {}
		for i, u in ipairs(s.units) do at[u.token] = i end
		eq(s.units[at.party1].name, FIRST)
		eq(s.units[at.party2].name, SECOND)
		eq(s.units[at.player].name, "Zoë-Ørsted")
		truthy(s.units[at.player].me, "the player is known by its unit, not by its name")
		local plain = Mock.ns.Export.Names(false)
		eq(plain:Unit(s, at.party1), FIRST)
		eq(plain:Unit(s, at.party2), SECOND)
		local replaced = Mock.ns.Export.Names(true)
		local one, two = replaced:Unit(s, at.party1), replaced:Unit(s, at.party2)
		truthy(one ~= two, "the same first name is two players")
		for _, word in ipairs({ one, two }) do without(word, "Anna", "Ørsted", "Brøndum", "Argent") end
	end)

	it("on a nameplate", function()
		Mock.units.Add("npc", { name = FIRST, hostile = true })
		local plate = Mock.plates.Show("nameplate1", "npc")
		eq(Mock.ns.PlateFrames.FrameOf(plate).parts.name:GetText(), FIRST)
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- As the game answers on WoW Forever: no realm, the surname as the second return (M18.16, ADR 0042)
---------------------------------------------------------------------------------------------------------------------
describe("Name Surname on the screen, Name-Surname-Forever in the file (M18.16, ADR 0042)", function()
	before_boot(function(M)
		M.features = { monitor = true, alerts = true, coach = true, recording = true, reports = true, timeline = true, analytics = true,
			export = true, plates = true }
		M.player.realm = ""
	end)

	local function names() return Mock.ns.Session end

	-- A recorded fight: the player, two members with one first name, a companion of the game that is no player, a boss.
	local function record(boss)
		local pull = Fight.new{
			player = { name = "Zoë", server = "Ørsted", class = "MAGE", role = "DAMAGER", ranged = true },
			party = { { key = "one", name = "Anna", server = "Bell", role = "TANK" }, { key = "two", name = "Anna", server = "Moss-Lind" },
				{ key = "lone", name = "Corin" }, { key = "npc", name = "Captain Garrick", isPlayer = false } },
			mobs = { boss or { key = "boss", name = "Big Boss", tokens = { "target" } } },
		}
		if boss then Mock.units.Get("boss").isPlayer = true end   -- the mock's enemies are mobs unless told otherwise
		pull:at(0):start():threat("boss", "one", 1000):threat("boss", "two", 500):threat("boss", "player", 400)
			:threat("boss", "lone", 300):threat("boss", "npc", 200)
		pull:at(10):stop()
		pull:finish()
		Mock.Advance(20)
		local s = AzerothThreatwardenDB.sessions[#AzerothThreatwardenDB.sessions]
		notNil(s, "recorded")
		local at = {}
		for i, u in ipairs(s.units) do at[u.token] = i end
		return s, at
	end

	it("asks for the surname of players only, and never guesses one", function()
		local U = Mock.ns.Compat.Unit
		Mock.units.Add("a", { name = "Anna", server = "Bell", tokens = { "focus" } })
		eq(U.Name("focus"), "Anna Bell")
		Mock.units.Get("a").server = nil
		eq(U.Name("focus"), "Anna", "no surname")
		Mock.units.Get("a").server = ""
		eq(U.Name("focus"), "Anna", "an empty one")
		Mock.units.Get("a").server = Mock.Secret("string")
		eq(U.Name("focus"), "Anna", "a secret one")
		Mock.units.Get("a").name, Mock.units.Get("a").server = "Anna Bell", "Bell"
		eq(U.Name("focus"), "Anna Bell", "already in the first answer")
		Mock.units.Add("m", { name = "Gorrak", server = "Bell", hostile = true, tokens = { "mouseover" } })
		eq(U.Name("mouseover"), "Gorrak", "a mob")
		Mock.player.realm = "Test Realm"
		Mock.units.Get("a").name = "Anna"
		eq(U.Name("focus"), "Anna", "where there are realms the second answer is one")
	end)

	it("writes and reads the two forms, and leaves any other name alone", function()
		local S = names()
		for shown, saved in pairs({ ["Anna Bell"] = "Anna-Bell-Forever", ["Anna Moss-Lind"] = "Anna-Moss-Lind-Forever",
			["Anna Van Bell"] = "Anna-Van Bell-Forever", ["Élodie Ørsted"] = "Élodie-Ørsted-Forever" }) do
			eq(S.SavedName(shown), saved)
			eq(S.SavedName(saved), saved, "again changes nothing")
			eq(S.NameOf({ name = saved }), shown)
			eq(S.NameOf({ name = shown }), shown)
		end
		for _, name in ipairs({ "Anna", "Anna-Bell", "Anna-Ørsted-Argent Dawn" }) do
			eq(S.SavedName(name), name)
			eq(S.NameOf({ name = name }), name)
		end
		eq(S.SavedName(nil), nil)
		eq(S.NameOf(nil), nil)
		eq(S.NameOf({}), nil)
		eq(S.NameOf({ name = "" }), nil)
	end)

	it("in the monitor, the recording, the report, the timeline and the export", function()
		local s, at = record()
		eq(s.units[at.player].name, "Zoë-Ørsted-Forever")
		eq(s.units[at.party1].name, "Anna-Bell-Forever")
		eq(s.units[at.party2].name, "Anna-Moss-Lind-Forever")
		eq(s.units[at.party3].name, "Corin", "no surname: nothing is added")
		eq(s.units[at.party4].name, "Captain Garrick", "no player: as it is")
		eq(s.mobs[1].name, "Big Boss", "a mob: as it is")
		eq(Mock.ns.ThreatScanner.RecordOf("party1").unitName, "Anna Bell")
		eq(Mock.ns.ThreatScanner.RecordOf("party2").unitName, "Anna Moss-Lind")
		local report, model
		Mock.ns.Report.Build(s.id, function(r) report = r end)
		Mock.ns.Timeline.Build(s.id, function(m) model = m end)
		Mock.Advance(3, 0.02)
		notNil(report)
		notNil(model)
		for token, shown in pairs({ player = "Zoë Ørsted", party1 = "Anna Bell", party2 = "Anna Moss-Lind", party3 = "Corin",
			party4 = "Captain Garrick" }) do
			eq(Mock.ns.Report.UnitName(report, at[token]), shown)
			eq(Mock.ns.Timeline.UnitName(model, at[token]), shown)
			eq(Mock.ns.Export.Names(false):Unit(s, at[token]), shown)
		end
		eq(Mock.ns.Timeline.MobName(model, 1), "Big Boss")
		local replaced = Mock.ns.Export.Names(true)
		local one, two = replaced:Unit(s, at.party1), replaced:Unit(s, at.party2)
		truthy(one ~= two, "the same first name is two players")
		for _, word in ipairs({ one, two }) do without(word, "Anna", "Bell", "Moss", "Forever") end
		eq(#Mock.errors, 0)
	end)

	it("of an enemy player too", function()
		local s = record({ key = "boss", name = "Dain", server = "Holt", tokens = { "target" } })
		eq(s.mobs[1].name, "Dain-Holt-Forever")
		for _, h in ipairs(Mock.ns.Storage.List()) do
			if h.id == s.id then eq(h.enemy.name, "Dain Holt", "in the list of the recordings") end
		end
	end)

	it("on a nameplate, a secret surname left out", function()
		local U = Mock.units
		U.Add("rival", { name = "Dain", server = "Holt", hostile = true })
		U.Get("rival").isPlayer = true
		local text = CreateFrame("Frame"):CreateFontString(nil, nil, "GameFontNormal")
		U.SetToken("nameplate1", "rival")
		truthy(Mock.ns.Compat.Plates.FillName(text, "nameplate1", "Unknown"))
		eq(text:GetText(), "Dain Holt")
		U.Get("rival").server = Mock.Secret("string")
		truthy(Mock.ns.Compat.Plates.FillName(text, "nameplate1", "Unknown"))
		eq(text:GetText(), "Dain")
	end)

	it("reads the first names saved before", function()
		local s, at = record()
		s.units[at.party1].name = "Anna"
		eq(Mock.ns.Export.Names(false):Unit(s, at.party1), "Anna")
	end)

	it("and the saved form of another player stays out of /atw debug", function()
		local text = report({ name = "Zoë", server = "Ørsted", realm = "" }, { "a: Anna-Moss-Lind-Forever died, not WoW Forever",
			"b: Zoë-Ørsted-Forever died" })
		cleaned(text, "a: <player> died, not WoW Forever")
		cleaned(text, "b: <player> died")
	end)
end)
