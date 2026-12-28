-- Data/FeatureToggles.lua (M23.2, SPEC-03 §8, ADR 0034): the functions the player sees, as data. The list is that of
-- SPEC-03 §8.2 and no developer's switch is left without a row or a reason; every path has its rule and its default; what
-- cannot be used says why, the first cause first; the page's button turns on all but the optional ones, one a frame, and
-- never the announcement; with the `featuretoggles` switch off the new keys do not count and nothing can be written.

-- Every switch on, those that no version has yet included.
local ALL = { monitor = true, alerts = true, coach = true, recording = true, reports = true, timeline = true, replay = true,
	analytics = true, export = true, multitarget = true, profiles = true, heatmap = true, accessibility = true, zeroclutter = true,
	aggrolost = true, timetopull = true, rolesignals = true, plates = true, preaggro = true, platethreat = true, classadvice = true,
	tactics = true, callicons = true, coachflee = true, coachpet = true, vigilwarden = true, explain = true, cursorthreat = true,
	alertflash = true, rangebands = true, proximity = true, restguard = true, clicktarget = true, direction = true,
	groupdistance = true, ccannounce = true, poolalert = true, featuretoggles = true, news = true }
local OPTIONAL = { "announce", "cursor", "direction", "flash", "group", "heatRaid", "mobWindow", "near", "pool", "preAggro",
	"vigilMark" }

local function FT() return Mock.ns.FeatureToggles end
local function C() return Mock.ns.Config end
local function Features() return Mock.ns.Features end
local function get(id) return C():Get(FT().Get(id).path) end
local function set(id, on) truthy(C():Set(FT().Get(id).path, on), id) end
local function why(id) return { FT().Why(id) } end
local function frame() Mock.Advance(0.02, 0.02) end
local function wanted()
	local out = {}
	for _, row in ipairs(FT().LIST) do out[row.id] = FT().Wanted(row.id) end
	return out
end
-- Writes every choice, without going through Set.
local function every(on) for _, row in ipairs(FT().LIST) do set(row.id, on) end end

local function allSwitches(M) M.features = ALL end

describe("the list of the functions (SPEC-03 §8.2)", function()
	it("has the 40 rows, in the order of the page, in eight groups", function()
		local ids, groups, counts = {}, {}, {}
		for _, row in ipairs(FT().LIST) do
			ids[#ids + 1] = row.id
			if groups[#groups] ~= row.group then groups[#groups + 1] = row.group end
			counts[row.group] = (counts[row.group] or 0) + 1
			eq(FT().Get(row.id), row)
		end
		deepEq(ids, { "monitor", "minimal", "heatRows", "heatRaid", "alerts",
			"coach", "signals", "coachPet", "coachFlee", "advice", "tactics",
			"announce",
			"recording", "reports", "aggroLost", "timeline", "replay", "analytics", "export",
			"mobs", "mobWindow", "timeToPull", "preAggro",
			"plates", "plateThreat", "plateAdvice", "callIcons", "callIconsWindow", "vigilMark",
			"vigil", "explain", "cursor", "flash", "near", "rest", "click", "direction", "group", "pool",
			"news" })
		deepEq(groups, FT().GROUPS, "each group once, together")
		deepEq(counts, { monitor = 5, coach = 6, announce = 1, recording = 7, mobs = 4, plates = 6, vigil = 10, addon = 1 })
		isNil(FT().Get("nothing"))
	end)

	it("has no id, name or key twice, and every key has a yes-or-no rule and a default", function()
		local seen = {}
		local function once(what, value)
			falsy(seen[what .. value], what .. " twice: " .. value)
			seen[what .. value] = true
		end
		for _, row in ipairs(FT().LIST) do
			once("id ", row.id)
			once("path ", row.path)
			once("label ", row.labelKey)
			once("note ", row.noteKey)
			local rule = C().rules[row.path]
			notNil(rule, row.path)
			eq(rule.type, "boolean", row.path)
			eq(type(C():Get(row.path)), "boolean", row.path)
			eq(C():Get(row.path), row.default, row.id)
		end
	end)

	it("gives the twelve functions without a key one of settings.features, and no other key is there", function()
		local own = {}
		for _, row in ipairs(FT().LIST) do
			eq(row.own, row.path == "account.settings.features." .. row.id, row.id)
			if row.own then
				own[row.id] = true
				truthy(row.default, row.id .. " is on, as it was")
			end
		end
		-- the popup after an update has its key since M25.3 and its row since M25.6 (SPEC-13 §4.3): the thirteenth
		deepEq(own, C().FEATURE_DEFAULTS)
	end)

	it("saves twelve in the role profile, one for the character and the rest for the account (§8.3)", function()
		local inProfile, char, account = {}, {}, 0
		for _, row in ipairs(FT().LIST) do
			if C().PROFILE_PATHS[row.path] then inProfile[#inProfile + 1] = row.id
			elseif row.path:find("^char%.") then char[#char + 1] = row.id
			else account = account + 1 end
		end
		deepEq(inProfile, { "heatRows", "heatRaid", "alerts", "coach", "signals", "coachPet", "coachFlee", "advice", "tactics",
			"mobs", "timeToPull", "preAggro" })
		deepEq(char, { "mobWindow" })
		eq(account, 27)
		falsy(C().PROFILE_PATHS[FT().Get("announce").path], "a role never starts writing to others (ADR 0033)")
	end)

	it("calls optional the eleven that are off in a new installation", function()
		local out = {}
		for _, row in ipairs(FT().LIST) do
			eq(row.optional, not row.default, row.id)
			if row.optional then out[#out + 1] = row.id end
		end
		table.sort(out)
		deepEq(out, OPTIONAL)
	end)

	it("needs only functions that exist, with what those need before them, and in no circle", function()
		local at = {}
		for i, row in ipairs(FT().LIST) do at[row.id] = i end
		for i, row in ipairs(FT().LIST) do
			local before = {}
			for _, need in ipairs(row.needs) do
				truthy(at[need], row.id .. " needs " .. need)
				-- earlier in the list, but for the mark of the plates, which needs the functions of the last card (and nothing
				-- turns it on in bulk)
				truthy(at[need] < i or row.optional, row.id .. " comes after " .. need)
				for _, deeper in ipairs(FT().Get(need).needs) do
					truthy(before[deeper], row.id .. " says " .. deeper .. " before " .. need)
				end
				ne(need, row.id)
				before[need] = true
			end
		end
	end)

	it("has the names the functions already have on their cards; the new ones are FEATURE_ and the id", function()
		local new = {}
		for _, row in ipairs(FT().LIST) do
			eq(row.noteKey, "FEATURE_" .. row.id:upper() .. "_NOTE")
			if row.own then
				eq(row.labelKey, "FEATURE_" .. row.id:upper())
				new[#new + 1] = row.id
			end
		end
		eq(#new, 13)
	end)

	-- M23.3 wrote the texts: all 39 names and all 39 lines exist in English and in Italian, and in every machine file
	-- A note shown after "Optional ·" is a continuation and begins in lower case; that of a function that is on by default stands
	-- alone and begins with a capital, as the others of the page do (M25.7). Checked in English and Italian.
	it("begins the note of a function that is on by default with a capital", function()
		Mock.WholeLocales()
		for _, code in ipairs({ "enUS", "itIT" }) do
			local strings = Mock.ns.Locale.Strings(code)
			for _, row in ipairs(FT().LIST) do
				if not row.optional then
					local first = rawget(strings, row.noteKey):sub(1, 1)
					truthy(not first:find("%l"), code .. " " .. row.noteKey .. " begins in lower case")
				end
			end
		end
	end)

	it("has the name and the line of every function, in every language", function()
		Mock.WholeLocales()
		local Locale = Mock.ns.Locale
		local codes = { "enUS", "itIT" }
		for _, code in ipairs(Mock.ns.Config.LANGUAGES) do
			local strings = code ~= "auto" and code ~= "enUS" and code ~= "itIT" and Locale.Strings(code)
			if strings and rawget(strings, "LANGUAGE_REVIEW") == "machine" then codes[#codes + 1] = code end
		end
		truthy(#codes >= 25, "the languages: " .. #codes)
		for _, code in ipairs(codes) do
			local strings = Locale.Strings(code)
			for _, row in ipairs(FT().LIST) do
				for _, key in ipairs({ row.labelKey, row.noteKey }) do
					local text = rawget(strings, key)
					truthy(type(text) == "string" and text ~= "", code .. " " .. key)
				end
			end
			for _, key in ipairs({ "PAGE_FEATURES", "FEATURES_INTRO", "FEATURES_PROFILE", "FEATURES_ALL", "FEATURES_ALL_CONFIRM",
				"FEATURES_ALL_NOTE", "FEATURE_OPTIONAL", "WHY_OFF_VERSION", "WHY_OFF_MODULE", "WHY_OFF_FIRST", "WHY_OFF_FEATURE",
				"CMD_FEATURE_OFF" }) do
				truthy(type(rawget(strings, key)) == "string", code .. " " .. key)
			end
		end
		-- in English, the 69 texts of this step and the three of the fortieth row (M25.6)
		local en = Locale.Strings("enUS")
		local n = 0
		for key in pairs(en) do
			if key:find("^FEATURE_") or key:find("^FEATURES_") or key == "PAGE_FEATURES" or key == "CMD_FEATURE_OFF"
				or key == "WHY_OFF_VERSION" or key == "WHY_OFF_MODULE" or key == "WHY_OFF_FIRST" or key == "WHY_OFF_FEATURE" then
				n = n + 1
			end
		end
		eq(n, 72)
	end)
end)

describe("the developer's switches (SPEC-03 §8.4)", function()
	local function without(features, rows, reasons)
		local has, out = {}, {}
		for _, row in ipairs(rows) do has[row.switch] = true end
		for name, value in pairs(features) do
			if type(value) == "boolean" and not has[name] and type(reasons[name]) ~= "string" then out[#out + 1] = name end
		end
		table.sort(out)
		return out
	end

	it("each have a row or a written reason", function()
		deepEq(without(Features(), FT().LIST, FT().NO_ROW), {}, "a new switch needs a row in LIST, or its reason in NO_ROW")
		for name, reason in pairs(FT().NO_ROW) do
			eq(type(Features()[name]), "boolean", name .. " is a switch")
			truthy(#reason > 10, name)
			for _, row in ipairs(FT().LIST) do ne(row.switch, name, "a row or a reason, not both") end
		end
		for _, row in ipairs(FT().LIST) do
			eq(type(Features()[row.switch]), "boolean", row.id)
			for _, name in ipairs(row.with) do eq(type(Features()[name]), "boolean", row.id) end
		end
	end)

	it("a new one with neither is found", function()
		local features = { monitor = true, brandnew = false, rangebands = true, On = function() end }
		deepEq(without(features, FT().LIST, FT().NO_ROW), { "brandnew" })
	end)
end)

describe("why a function cannot be used (SPEC-03 §8.6)", function()
	before_boot(allSwitches)

	it("says nothing of what can, and IsOn follows the choice", function()
		every(true)
		for _, row in ipairs(FT().LIST) do
			deepEq(why(row.id), {}, row.id)
			truthy(FT().IsOn(row.id), row.id)
			truthy(FT().Wanted(row.id), row.id)
		end
		for _, row in ipairs(FT().LIST) do
			set(row.id, false)
			falsy(FT().Wanted(row.id), row.id)
			falsy(FT().IsOn(row.id), row.id)
			deepEq(why(row.id), {}, row.id .. ": off by choice is no reason")
			set(row.id, true)
		end
		deepEq(why("nothing"), { "WHY_OFF_VERSION" })
		eq(FT().IsOn("nothing"), false)
		eq(FT().Wanted("nothing"), false)
	end)

	it("says the version for its own switch and for every switch it cannot do without", function()
		every(true)
		local function off(switch)
			Features()[switch] = false
			local out = {}
			for _, row in ipairs(FT().LIST) do
				local reason = FT().Why(row.id)
				if reason then
					eq(reason, "WHY_OFF_VERSION", switch .. ": " .. row.id)
					falsy(FT().IsOn(row.id))
					truthy(FT().Wanted(row.id), "the choice stays")
					out[#out + 1] = row.id
				end
			end
			Features()[switch] = true
			return out
		end
		deepEq(off("coachflee"), { "coachFlee" })
		deepEq(off("timetopull"), { "timeToPull" })
		deepEq(off("coach"), { "coach", "signals", "coachPet", "coachFlee", "advice", "tactics", "plateAdvice" })
		deepEq(off("classadvice"), { "advice", "tactics" })
		deepEq(off("reports"), { "reports", "aggroLost", "timeline", "replay", "analytics", "export" })
		deepEq(off("platethreat"), { "plateThreat", "plateAdvice", "callIcons", "callIconsWindow" })
		deepEq(off("rangebands"), { "vigilMark", "near", "rest", "click", "direction", "group" })
		deepEq(off("proximity"), { "vigilMark", "near", "rest", "click", "direction" })
		deepEq(off("vigilwarden"), { "vigilMark", "vigil", "explain", "cursor", "flash", "near", "rest", "click", "direction",
			"group", "pool" })
		deepEq(off("featuretoggles"), {}, "the page's own switch is nobody's reason")
	end)

	it("agrees with the combined switches of Core/Features.lua", function()
		every(true)
		local F = Features()
		local same = { plateThreat = F.PlateThreat, tactics = F.Tactics, coachFlee = F.CoachFlee, coachPet = F.CoachPet,
			near = F.Proximity, direction = F.Direction, group = F.GroupDistance, pool = F.PoolAlert, callIcons = F.CallIcons }
		for _, name in ipairs({ "plates", "platethreat", "tactics", "classadvice", "coach", "coachflee", "coachpet", "proximity",
			"vigilwarden", "rangebands", "direction", "groupdistance", "poolalert", "callicons", "reports" }) do
			F[name] = false
			for id, fn in pairs(same) do
				-- tactics asks for the Coach here too: SPEC-03 §8.2 says it, Features.Tactics leaves it to the Coach
				if not (name == "coach" and id == "tactics") then eq(FT().IsOn(id), fn(), name .. ": " .. id) end
			end
			F[name] = true
		end
	end)

	it("says the module that is not loaded, by its name", function()
		boot(function(M) M.addons = { AzerothThreatwarden_Plateswarden = false } end)
		every(true)
		for _, row in ipairs(FT().LIST) do
			deepEq(why(row.id), row.group == "plates" and { "WHY_OFF_MODULE", "Plateswarden" } or {}, row.id)
		end
		boot(function(M) M.addons = { AzerothThreatwarden_Plateswarden = true, AzerothThreatwarden_Vigilwarden = false } end)
		every(true)
		for _, row in ipairs(FT().LIST) do
			deepEq(why(row.id), (row.group == "vigil" or row.id == "vigilMark") and { "WHY_OFF_MODULE", "Vigilwarden" } or {}, row.id)
		end
	end)

	it("says the client, with the conditions of the function's card", function()
		every(true)
		local Compat = Mock.ns.Compat
		local function client(ids, note)
			local said = {}
			for _, row in ipairs(FT().LIST) do
				local reason = FT().Why(row.id)
				if reason then eq(reason, "WHY_OFF_CLIENT", row.id) said[#said + 1] = row.id end
			end
			deepEq(said, ids, note)
		end
		local ranges = Compat.capabilities.ranges
		Compat.capabilities.ranges = { state = "missing" }
		client({ "vigilMark", "near", "rest", "click", "direction", "group" })
		Compat.capabilities.ranges = ranges
		for path, ids in pairs({ ["plates.BehindCamera"] = { "direction" }, ["ui.FlashClientIcon"] = { "flash" },
			["chat.Send"] = { "announce" }, ["event.Unit"] = { "announce", "pool" } }) do
			local was = Compat.api[path]
			Compat.api[path] = { state = "missing" }
			client(ids, path)
			Compat.api[path] = was
		end
		client({})
		-- stopped until the next /reload is not a client without it: the card leaves the switch alone too
		Mock.ns.ControlNotice.Reason = function() return "blocked" end
		client({})
	end)

	it("says which one to turn on first, the first of them in their order", function()
		every(true)
		for _, row in ipairs(FT().LIST) do
			for i, need in ipairs(row.needs) do
				-- everything from this one on is off: this one is said
				for j = i, #row.needs do set(row.needs[j], false) end
				deepEq(why(row.id), { "WHY_OFF_FIRST", need }, row.id)
				falsy(FT().IsOn(row.id))
				truthy(FT().Wanted(row.id), "the choice stays")
				for j = i, #row.needs do set(row.needs[j], true) end
			end
		end
	end)

	it("says the first cause in order: the version, the module, the client, the function it needs", function()
		every(true)
		local Compat = Mock.ns.Compat
		local module = Mock.ns.Vigil.Module
		set("vigil", false)
		deepEq(why("near"), { "WHY_OFF_FIRST", "vigil" })
		Compat.capabilities.ranges = { state = "missing" }
		deepEq(why("near"), { "WHY_OFF_CLIENT" })
		Mock.ns.Vigil.Module = function() return "version" end
		deepEq(why("near"), { "WHY_OFF_MODULE", "Vigilwarden" })
		Features().proximity = false
		deepEq(why("near"), { "WHY_OFF_VERSION" })
		Mock.ns.Vigil.Module = module
	end)

	-- A function that works has everything it needs working: no reason of one is hidden from those that hang on it.
	it("never lets a function work without those it needs, and agrees with the parts of Vigilwarden", function()
		local rows = FT().LIST
		math.randomseed(23)
		for round = 1, 150 do
			for _, row in ipairs(rows) do
				C():Batch(function() C():Set(row.path, math.random(5) > 1) end)
			end
			local switch = rows[math.random(#rows)].switch
			Features()[switch] = round % 3 ~= 0
			for _, row in ipairs(rows) do
				if FT().IsOn(row.id) then
					for _, need in ipairs(row.needs) do truthy(FT().IsOn(need), row.id .. " without " .. need) end
				end
			end
			for id, part in pairs({ explain = "explain", cursor = "cursor", near = "proximity", rest = "rest",
				click = "click", direction = "direction", group = "group", pool = "pool" }) do
				eq(FT().IsOn(id), Mock.ns.Vigil.PartOn(part), id)
			end
			Features()[switch] = true
		end
	end)

	it("answers for the shared parts: at least one works", function()
		every(false)
		eq(FT().AnyOn({ "near", "group" }), false)
		eq(FT().AnyOn({}), false)
		set("group", true)
		eq(FT().AnyOn({ "near", "group" }), false, "it waits for Vigilwarden")
		set("vigil", true)
		eq(FT().AnyOn({ "near", "group" }), true)
	end)
end)

describe("a choice written (SPEC-03 §8.9)", function()
	before_boot(allSwitches)

	it("goes to the function's own key, in the profile too, and comes back after a /reload", function()
		local paths = {}
		Mock.ns.Bus.On("CONFIG_CHANGED", function(path)
			if path ~= "char.ui.mobs.shown" then paths[#paths + 1] = path end   -- the mob window opens: its own note
		end)
		truthy(FT().Set("signals", false))
		truthy(FT().Set("replay", false))
		truthy(FT().Set("mobWindow", true))
		truthy(FT().Set("replay", false), "the same value again")
		deepEq(paths, { "account.settings.features.signals", "account.settings.features.replay", "char.ui.mobs.window" })
		eq(AzerothThreatwardenDB.profiles.damager.features.signals, false)
		eq(AzerothThreatwardenDB.profiles.tank.features.signals, true)
		isNil(AzerothThreatwardenDB.profiles.damager.features.replay, "the same for every role")
		Mock.Reload()
		falsy(FT().Wanted("signals"))
		falsy(FT().Wanted("replay"))
		truthy(FT().Wanted("mobWindow"))
	end)

	it("is refused for a function that cannot be used, or that does not exist, and on read-only data", function()
		deepEq({ FT().Set("nothing", true) }, { false, "unknown" })
		Features().coachflee = false
		deepEq({ FT().Set("coachFlee", false) }, { false, "WHY_OFF_VERSION" })
		eq(get("coachFlee"), true)
		set("reports", false)
		deepEq({ FT().Set("replay", false) }, { false, "WHY_OFF_FIRST" })
		eq(get("replay"), true)
		falsy(FT().Set("monitor", "no"))
		eq(get("monitor"), true)
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 10, settings = {} } } end)
		deepEq({ FT().Set("monitor", false) }, { false, "read-only" })
		deepEq({ FT().TurnOnStandard() }, { false, "read-only" })
		falsy(FT().Running())
	end)
end)

describe("turning on all but the optional (SPEC-03 §8.7, SPEC-09 Q158)", function()
	before_boot(allSwitches)

	-- Runs it to its end; returns what was written in each frame.
	local function run()
		local frames, now, count = {}, {}, nil
		Mock.ns.Bus.On("CONFIG_CHANGED", function(path) now[#now + 1] = path end)
		eq(FT().TurnOnStandard(function(n)
			falsy(FT().Running(), "over when it says so")
			count = n
		end), true)
		eq(#now, 0, "nothing in the frame of the click")
		for _ = 1, 60 do
			if count then break end
			truthy(FT().Running())
			frame()
			truthy(#now <= 1, "one function a frame: " .. table.concat(now, ", "))
			if now[1] then frames[#frames + 1] = now[1] end
			now = {}
		end
		eq(count, #frames, "it ended, and says how many it turned on")
		return frames
	end

	it("after everything was turned off: the 29, one a frame, and the eleven stay off", function()
		every(false)
		eq(#run(), 29)
		for _, row in ipairs(FT().LIST) do eq(FT().Wanted(row.id), not row.optional, row.id) end
		eq(#Mock.errors, 0)
	end)

	it("with the optional ones on: they stay on, and only what is off is written", function()
		every(true)
		set("announce", false)
		set("coach", false)
		set("vigil", false)
		deepEq(run(), { "account.settings.coach.enabled", "account.settings.vigil.enabled" })
		local now = wanted()
		for _, id in ipairs(OPTIONAL) do eq(now[id], id ~= "announce", id) end
	end)

	it("with nothing to do it writes nothing, and says so", function()
		deepEq(run(), {})
	end)

	it("never writes the announcement, whatever its default becomes (FT-09, ADR 0033)", function()
		local path = FT().Get("announce").path
		C().defaults.account.settings.announce.enabled = true
		FT().Get("announce").default, FT().Get("announce").optional = true, false
		every(false)
		for _, written in ipairs(run()) do ne(written, path) end
		eq(get("announce"), false)
		falsy(Mock.ns.ControlNotice.Listening())
		set("announce", true)      -- its own switch is the only one that does
		eq(get("announce"), true)
	end)

	it("wants again what cannot be used now too, so that it works when its cause ends", function()
		every(false)
		Features().coachflee = false
		run()
		eq(get("coachFlee"), true)
		falsy(FT().IsOn("coachFlee"))
	end)

	it("runs once at a time, goes on in a fight, and stops at a /reload with what it did", function()
		every(false)
		for _ = 1, 20 do frame() end   -- the Monitor off took the window to Reports, which draws its report over some frames
		truthy(FT().TurnOnStandard())
		deepEq({ FT().TurnOnStandard() }, { false, "running" })
		frame()
		Mock.combat.Enter()
		frame()
		frame()
		Mock.combat.Leave()
		eq(get("monitor"), true)
		eq(get("minimal"), true)
		Mock.Reload()
		falsy(FT().Running())
		local n = 0
		for _, row in ipairs(FT().LIST) do if FT().Wanted(row.id) then n = n + 1 end end
		eq(n, 3, "the ones already done stay on, the rest stays off")
		frame()
		eq(get("plates"), false)
		truthy(FT().TurnOnStandard(), "and it can be asked again")
	end)

	it("turns them on at once on a client without frames, and is not left running", function()
		every(false)
		LibStub("AzerothLib-Jobs-1.0").frame = nil
		local count
		truthy(FT().TurnOnStandard(function(n) count = n end))
		falsy(FT().Running())
		truthy(count and count > 10, tostring(count))
		eq(get("monitor"), true)
	end)
end)

describe("with the featuretoggles switch off (the code up to v0.22.0)", function()
	local KEYS = { "monitor", "signals", "coachPet", "coachFlee", "timeToPull", "reports", "aggroLost", "timeline", "replay",
		"analytics", "export", "plateThreat" }

	before_boot(function(M) M.features = { featuretoggles = false } end)

	it("the new keys exist and do not count", function()
		eq(Features().On("featuretoggles"), false)
		for _, id in ipairs(KEYS) do
			eq(get(id), true, id)
			set(id, false)
			eq(FT().Wanted(id), false, "the choice is kept")
		end
		for _, id in ipairs({ "monitor", "signals", "reports", "timeline", "replay", "analytics", "export" }) do
			eq(FT().IsOn(id), true, id)
		end
		deepEq(why("minimal"), {}, "a need off by a key that does not count is not off")
		set("alerts", false)
		eq(FT().IsOn("alerts"), false, "the keys of before count")
	end)

	it("nothing can be written, nothing listens and /atw debug has no section", function()
		deepEq({ FT().Set("alerts", false) }, { false, "off" })
		deepEq({ FT().TurnOnStandard() }, { false, "off" })
		eq(get("alerts"), true)
		for _, section in ipairs(AzerothThreatwarden.debugSections) do ne(section.title, FT().SECTION) end
		local source = Mock.ReadSource("AzerothThreatwarden/Data/FeatureToggles.lua")
		falsy(source:find("Bus%.On") or source:find("RegisterEvent") or source:find("CreateFrame"), "no listener, event or frame")
	end)

	-- Every module of today with every new key off: what is registered, what ticks and what is on screen is the same.
	it("the addon is the same with every new key off", function()
		local function fight(off)
			boot(function(M) M.shipped, M.features = true, { featuretoggles = false } end)
			if off then for _, id in ipairs(KEYS) do set(id, false) end end
			Mock.ns.Window:Open()
			local raid = Raid.new{ adds = 4 }
			raid:advance(3)
			local texts = {}
			local function walk(w)
				if w.IsShown and not w:IsShown() then return end
				if w.GetText and w:GetText() then texts[#texts + 1] = w:GetText() end
				for _, child in ipairs(w._children or {}) do walk(child) end
			end
			walk(UIParent)
			return { events = Mock.AllEvents(), ticks = Mock.ns.Scheduler.Active(),
				texts = texts, scans = Mock.ns.ThreatScanner.scans, sessions = Mock.ns.Recorder.current ~= nil }
		end
		local before, after = fight(false), fight(true)
		truthy(#before.texts > 10)
		truthy(before.sessions)
		deepEq(after, before)
	end)
end)

describe("/atw debug, section Features (player)", function()
	before_boot(allSwitches)

	it("counts what works and lists the rest by its id, with the cause", function()
		every(true)
		deepEq(FT().DebugLines(), { "functions: 40, working: 40", "turned off by the player: 0", "optional, not turned on: 0",
			"waiting for another one: 0", "not available: 0" })
		set("reports", false)
		set("heatRaid", false)
		set("alerts", false)
		Features().coachflee = false
		Mock.ns.Compat.api["plates.BehindCamera"] = { state = "missing" }
		deepEq(FT().DebugLines(), { "functions: 40, working: 29",
			"turned off by the player: 2 · alerts, reports",
			"optional, not turned on: 1 · heatRaid",
			"waiting for another one: 6 · aggroLost (reports), timeline (reports), replay (reports), analytics (reports), "
				.. "export (reports), flash (alerts)",
			"not available: 2 · coachFlee (version), direction (client)" })
		local report = Mock.ns.Diagnostics.Report()
		contains(report, "== Features (player) ==")
		contains(report, "turned off by the player: 2")
	end)
end)

-- The fortieth row, `news`, is not out yet while its developer's switch is off (M25.6, SPEC-13 §4.3): it is in the list and
-- the player sees nothing of it, as of the button of Info.
describe("a function that is not out yet (unseen)", function()
	before_boot(function(M)
		M.features = {}
		for name, value in pairs(ALL) do M.features[name] = value end
		M.features.news = false
	end)

	it("is in the list, and Shown says no until its switch is on", function()
		eq(#FT().LIST, 40)
		local row = FT().Get("news")
		truthy(row.unseen)
		falsy(FT().Shown(row))
		truthy(FT().Shown(FT().Get("monitor")))
		deepEq({ FT().Why("news") }, { "WHY_OFF_VERSION" })
		Features().news = true
		truthy(FT().Shown(row))
		eq(FT().Why("news"), nil)
	end)

	it("is not counted by /atw debug", function()
		every(true)
		deepEq(FT().DebugLines()[1], "functions: 39, working: 39")
		Features().news = true
		deepEq(FT().DebugLines()[1], "functions: 40, working: 40")
	end)

	it("is not turned on by the button: 28 are, not 29", function()
		every(false)
		local count
		eq(FT().TurnOnStandard(function(n) count = n end), true)
		for _ = 1, 60 do
			if count then break end
			frame()
		end
		eq(count, 28)
		falsy(FT().Wanted("news"), "left as the player had it")
	end)
end)
