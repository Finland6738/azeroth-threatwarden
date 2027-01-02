-- The crowd control announcement (M24.3, SPEC-12 §1, ADR 0033): Data/ControlNotice.lua. The one function of the addon that
-- writes where other players read, so most of this file is about silence: no value the client hides in the text, nothing
-- sent while off, alone, dead, in a battleground, in the demo or with the chat closed, nothing sent later, nothing after a
-- call the game blocked. The client is Tests/mock/63_chat.lua: by default it hides what the documented client hides.

local ON, CHANNEL = "account.settings.announce.enabled", "account.settings.announce.channel"

local function CN() return Mock.ns.ControlNotice end
local function sent() return Mock.chat.sent end
local function set(path, value) truthy(Mock.ns.Config:Set(path, value), path) end
local function frame() Mock.Advance(0.02) end
local function texts()
	local out = {}
	for i, m in ipairs(sent()) do out[i] = m.channel .. ": " .. m.text end
	return out
end
-- A crowd control and the frame after it.
local function cc(def)
	Mock.control.Add(def)
	frame()
end
-- Waits until the window and the limit have forgotten everything.
local function rest() Mock.Advance(11) end

local function party(M) M.group.Set({ members = { { key = "mate", class = "PRIEST" } } }) end
local function raid(M) M.group.Set({ raid = true, members = { { key = "mate", class = "PRIEST" } } }) end

before_boot(function(M)
	M.features = { ccannounce = true }
	M.chat.expected = true
	party(M)
end)

local FIXED = "I am crowd controlled"

describe("one message for each crowd control (CN-02)", function()
	it("says the fixed sentence with what the documented client lets an addon read", function()
		set(ON, true)
		Mock.plates.Answer("player", "health", "secret")   -- as the client's documentation says
		cc()
		deepEq(texts(), { "PARTY: " .. FIXED })
		isNil(sent()[1].language)
		isNil(sent()[1].target)
		eq(CN().stats.kindSecret, 1)
		eq(CN().stats.leftSecret, 1)
		eq(CN().stats.healthSecret, 1)
	end)

	it("goes out on the next frame, not in the event", function()
		set(ON, true)
		Mock.control.Add()
		eq(#sent(), 0)
		frame()
		eq(#sent(), 1)
	end)

	it("repeats nothing for an update, whose event is not even registered", function()
		set(ON, true)
		cc()
		Mock.Advance(1)
		for _ = 1, 5 do
			Mock.control.Update()
			Mock.Advance(1)
		end
		eq(Mock.Listeners("LOSS_OF_CONTROL_UPDATE"), 0)
		eq(#sent(), 1)
	end)

	it("counts two effects 0.1 and 0.49 s apart as one spell, and 0.51 s as a new crowd control", function()
		set(ON, true)
		for _, case in ipairs({ { 0.1, 1 }, { 0.49, 1 }, { 0.51, 2 } }) do
			rest()
			local before = #sent()
			Mock.control.Add()
			Mock.Advance(case[1])
			Mock.control.Add()
			Mock.Advance(1)
			eq(#sent() - before, case[2], case[1])
		end
	end)

	it("measures the window from the first effect, so a chain of them does not silence a new one", function()
		set(ON, true)
		for _ = 1, 4 do
			Mock.control.Add()
			Mock.Advance(0.3)
		end
		eq(#sent(), 2, "at 0 and at 0.6 s")
		eq(CN().stats.joined, 2)
	end)

	it("announces a new one while the first still lasts", function()
		set(ON, true)
		cc({ readable = true, locType = "FEAR", timeRemaining = 6 })
		Mock.Advance(4)
		cc({ readable = true, locType = "STUN", timeRemaining = 3 })
		deepEq(texts(), { "PARTY: " .. FIXED .. ": feared, health 100%, 6 s left",
			"PARTY: " .. FIXED .. ": stunned, health 100%, 3 s left" })
	end)

	it("takes the best record of the frame: a known type before an unknown one, then the first", function()
		set(ON, true)
		Mock.control.Add()
		Mock.control.Add({ readable = true, locType = "STUN", timeRemaining = 3 })
		Mock.control.Add({ readable = true, locType = "ROOT", timeRemaining = 8 })
		frame()
		deepEq(texts(), { "PARTY: " .. FIXED .. ": stunned, health 100%, 3 s left" })
		eq(CN().stats.joined, 2)
	end)

	it("lets an effect that is not announced hide nothing: the stun that comes with a slow is told", function()
		set(ON, true)
		cc({ displayType = 0 })
		Mock.Advance(0.1)
		cc()
		eq(#sent(), 1)
		eq(CN().stats.notShown, 1)
	end)

	it("ignores another unit, a hidden unit and an index that is none", function()
		set(ON, true)
		Mock.control.Add({ unit = "party1" })
		Mock.Fire("LOSS_OF_CONTROL_ADDED", Mock.Secret("string"), 1)
		frame()
		eq(CN().stats.seen, 0)
		for _, index in ipairs({ 0, -1, 1.5, 99, "1", false }) do
			Mock.Fire("LOSS_OF_CONTROL_ADDED", "player", index)
			frame()
		end
		Mock.Fire("LOSS_OF_CONTROL_ADDED", "player", Mock.Secret("number"))
		Mock.Fire("LOSS_OF_CONTROL_ADDED", "player")
		frame()
		eq(CN().stats.seen, 8)
		eq(CN().stats.unread, 8)
		eq(Mock.chat.calls, 0)
	end)
end)

-- SPEC-12 §1.4: the table of the eight forms.
local FORMS = {
	{ nil, nil, nil, "I am crowd controlled", "Sono sotto CC" },
	{ "STUN", nil, nil, "I am crowd controlled: stunned", "Sono sotto CC: stordito" },
	{ nil, 62, nil, "I am crowd controlled, health 62%", "Sono sotto CC, vita 62%" },
	{ nil, nil, 4, "I am crowd controlled, 4 s left", "Sono sotto CC, ancora 4 s" },
	{ "STUN", 62, nil, "I am crowd controlled: stunned, health 62%", "Sono sotto CC: stordito, vita 62%" },
	{ "STUN", nil, 4, "I am crowd controlled: stunned, 4 s left", "Sono sotto CC: stordito, ancora 4 s" },
	{ nil, 62, 4, "I am crowd controlled, health 62%, 4 s left", "Sono sotto CC, vita 62%, ancora 4 s" },
	{ "STUN", 62, 4, "I am crowd controlled: stunned, health 62%, 4 s left",
		"Sono sotto CC: stordito, vita 62%, ancora 4 s" },
}
local BYTES = { 13, 23, 23, 25, 33, 35, 35, 45 }   -- the Italian ones, as the table of §1.4 says

describe("the text (SPEC-12 §1.4)", function()
	it("has its eight forms in English", function()
		for i, f in ipairs(FORMS) do eq(CN().Compose(f[1], f[2], f[3]), f[4], i) end
	end)

	it("has its eight forms in Italian, in the bytes of the specification", function()
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { language = "itIT" } } } end)
		for i, f in ipairs(FORMS) do
			eq(CN().Compose(f[1], f[2], f[3]), f[5], i)
			eq(#f[5], BYTES[i], i)
		end
		set(ON, true)
		Mock.plates.Answer("player", "health", "secret")
		cc()
		deepEq(texts(), { "PARTY: Sono sotto CC" })
	end)

	it("is sent in each of the eight forms, with only what the client let the addon read", function()
		set(ON, true)
		Mock.units.Get("player").health = 62
		for i, f in ipairs(FORMS) do
			rest()
			Mock.plates.Answer("player", "health", f[2] == nil and "secret" or nil)
			cc({ readable = true, locType = f[1] or "secret", timeRemaining = f[3] and 3.2 or "secret" })
			eq(sent()[i].text, f[4], i)
		end
		eq(#sent(), 8)
	end)

	it("leaves out a health or a time that makes no sense, and rounds the time up", function()
		local C = CN().Compose
		for _, bad in ipairs({ 0, -1, 101, 62.5, "62", false, 1 / 0, 0 / 0 }) do eq(C(nil, bad), FIXED, tostring(bad)) end
		for _, bad in ipairs({ 0, -1, 60.01, 61, "4", false, 1 / 0, 0 / 0 }) do eq(C(nil, nil, bad), FIXED, tostring(bad)) end
		eq(C(nil, 100, 0.1), FIXED .. ", health 100%, 1 s left")
		eq(C(nil, 1, 59.2), FIXED .. ", health 1%, 60 s left")
		for _, bad in ipairs({ "NOTHING", "stun", "", 5, false }) do eq(C(bad), FIXED, tostring(bad)) end
	end)

	it("never looks into a secret, whatever it stands for", function()
		for _, kind in ipairs({ "string", "number", "boolean", "table" }) do
			eq(CN().Compose(Mock.Secret(kind), Mock.Secret(kind), Mock.Secret(kind)), FIXED)
		end
	end)

	-- Every language: the longest form of every type under the limit of the door, no name, link or control character.
	it("fits its limit in the 25 languages with every type and the longest numbers, whole letters only", function()
		local codes = {}
		for _, name in ipairs(Mock.loadedFiles) do codes[#codes + 1] = name:match("^AzerothThreatwarden/Locales/(%a+)%.lua$") end
		eq(#codes, 25)
		local longest, where = 0, nil
		for _, code in ipairs(codes) do
			boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { language = code } } } end)
			eq(Mock.ns.Locale.Active(), code)
			local L, seen = Mock.ns.L, {}
			for word in pairs(CN().WORDS) do
				for n = 0, 7 do
					local kind = n % 2 == 1 and word or nil
					local health = math.floor(n / 2) % 2 == 1 and 100 or nil
					local left = n >= 4 and 60 or nil
					local text = CN().Compose(kind, health, left)
					local id = code .. " " .. word .. " " .. n
					truthy(#text <= 160, id .. ": " .. #text .. " bytes")
					if #text > longest then longest, where = #text, code end
					falsy(text:find("[%z\1-\31\127|]"), id)
					falsy(text:find("%%[sd]"), id)
					eq(text:find(L.CC_SAY, 1, true), 1, id .. " starts with the fixed sentence")
					eq(text:find(L[CN().WORDS[word]], 1, true) ~= nil, kind ~= nil, id)
					eq(text:find("100", 1, true) ~= nil, health ~= nil, id)
					eq(text:find("60", 1, true) ~= nil, left ~= nil, id)
					-- valid UTF-8: every lead byte has its continuation bytes
					falsy(text:gsub("[\1-\127]", ""):gsub("[\194-\223][\128-\191]", ""):gsub("[\224-\239][\128-\191][\128-\191]", "")
						:find("."), id)
				end
				falsy(seen[L[CN().WORDS[word]]], code .. ": two types with the same word")
				seen[L[CN().WORDS[word]]] = true
			end
		end
		T.log(("the longest message: %d bytes (%s)"):format(longest, where))
	end)

	it("drops the time first, then the health, then the type, if a translation were too long", function()
		local L = Mock.ns.L
		local long = {}
		for k, v in pairs({ CC_SAY = "say", CC_SAY_KIND = "say %s", CC_SAY_HEALTH = ("h"):rep(100) .. "%d",
			CC_SAY_TIME = ("t"):rep(100) .. "%d", CC_SAY_SEP = "%s, %s", CC_KIND_STUN = ("k"):rep(40) }) do long[k] = v end
		Mock.ns.L = setmetatable(long, { __index = L })
		eq(CN().Compose("STUN", 5, 5), "say " .. ("k"):rep(40) .. ", " .. ("h"):rep(100) .. "5")
		eq(CN().Compose("STUN", nil, 5), "say " .. ("k"):rep(40) .. ", " .. ("t"):rep(100) .. "5")
		long.CC_SAY_HEALTH = ("h"):rep(200) .. "%d"
		eq(CN().Compose("STUN", 5, 5), "say " .. ("k"):rep(40))
		long.CC_KIND_STUN = ("k"):rep(200)
		eq(CN().Compose("STUN", 5, 5), "say")
		-- and a fixed sentence too long reaches nobody: the door refuses it, nothing is cut
		long.CC_SAY = ("s"):rep(161)
		set(ON, true)
		cc()
		eq(Mock.chat.calls, 0)
		eq(CN().stats.refused, 1)
		Mock.ns.L = L
	end)
end)

describe("which crowd controls (SPEC-12 §1.3, Q155)", function()
	local ROWS = { STUN = "stunned", STUN_MECHANIC = "stunned", FEAR = "feared", FEAR_MECHANIC = "feared",
		CONFUSE = "disoriented", CHARM = "mind controlled", POSSESS = "mind controlled", ROOT = "rooted",
		SILENCE = "silenced", PACIFYSILENCE = "silenced", PACIFY = "pacified",
		SCHOOL_INTERRUPT = false, DISARM = false, SNARE = false }

	it("has exactly the rows of the specification", function()
		local n = 0
		for kind, value in pairs(CN().KINDS) do
			n = n + 1
			notNil(ROWS[kind], kind)
			eq(value == false, ROWS[kind] == false, kind)
		end
		eq(n, 14)
	end)

	it("says the word of each readable type, however the game shows it, and nothing for the last three", function()
		set(ON, true)
		Mock.plates.Answer("player", "health", "secret")
		for kind, word in pairs(ROWS) do
			for _, display in ipairs({ 0, 1, 2, "secret" }) do
				rest()
				local before = #sent()
				cc({ readable = true, locType = kind, timeRemaining = "secret", displayType = display })
				if word then
					eq(#sent(), before + 1, kind)
					eq(sent()[#sent()].text, FIXED .. ": " .. word)
				else
					eq(#sent(), before, kind)
				end
			end
		end
	end)

	it("without a readable type announces only what the game shows for the whole time", function()
		set(ON, true)
		for _, case in ipairs({ { 2, 1 }, { 0, 0 }, { 1, 0 }, { 3, 0 }, { "secret", 0 }, { "nil", 0 }, { "2", 0 }, { -1, 0 },
			{ 1.5, 0 } }) do
			rest()
			local before = #sent()
			cc({ displayType = case[1] })
			eq(#sent() - before, case[2], tostring(case[1]))
		end
	end)

	it("takes a word that is not in the table for a type that cannot be read, never for a similar one", function()
		set(ON, true)
		for _, word in ipairs({ "STUNNED", "SLEEP", "stun", "STUN ", "", "nil", 5, "|cffff0000STUN", "FEAR\n" }) do
			rest()
			local before = #sent()
			cc({ readable = true, locType = word, timeRemaining = "nil", displayType = 2 })
			eq(sent()[before + 1].text, FIXED .. ", health 100%", tostring(word))
			rest()
			cc({ readable = true, locType = word, timeRemaining = "nil", displayType = 1 })
			eq(#sent(), before + 1, tostring(word))
		end
	end)
end)

describe("nothing the client hides is read, compared or sent (CN-03, CN-04)", function()
	it("touches only four fields of the record, never the spell, the text of the game or the school", function()
		set(ON, true)
		cc({ readable = true, locType = "STUN", timeRemaining = 4, displayText = "Hammer of Justice", spellID = 853 })
		deepEq(Mock.control.read, { record = 1, locType = 1, displayType = 1, priority = 1, timeRemaining = 1 })
		falsy(sent()[1].text:find("Hammer", 1, true))
	end)

	it("keeps a secret out of the text for every mix of hidden fields", function()
		set(ON, true)
		Mock.units.Get("player").health = 62
		for n = 0, 31 do
			rest()
			local function hide(bit, value) return math.floor(n / bit) % 2 == 1 and "secret" or value end
			Mock.plates.Answer("player", "health", hide(8))
			Mock.plates.Answer("player", "maxHealth", hide(16))
			local before = #sent()
			cc({ readable = true, locType = hide(1, "STUN"), timeRemaining = hide(2, 4), displayType = 2, priority = hide(4, 3) })
			eq(#sent(), before + 1)
			local text = sent()[#sent()].text
			eq(type(text), "string")
			eq(text:find("stunned", 1, true) ~= nil, n % 2 == 0, n)
			eq(text:find("4 s", 1, true) ~= nil, math.floor(n / 2) % 2 == 0, n)
			eq(text:find("62", 1, true) ~= nil, n < 8, n)
			falsy(text:find("?", 1, true))
		end
		eq(#Mock.errors, 0)
	end)

	it("is silent when the whole record is hidden, missing, an error or no record", function()
		set(ON, true)
		for _, answer in ipairs({ "secret", "nil", "error", 5, true }) do
			rest()
			Mock.control.answer = answer
			cc()
		end
		eq(Mock.chat.calls, 0)
		eq(CN().stats.unread, 5)
		eq(#Mock.errors, 0)
	end)

	it("never writes a name: not the player's, not the group's, not the realm's", function()
		Mock.player.name = "stunned"   -- not even when a name is a word of ours does anything change
		set(ON, true)
		cc({ readable = true, locType = "ROOT", timeRemaining = 4 })
		deepEq(texts(), { "PARTY: " .. FIXED .. ": rooted, health 100%, 4 s left" })
		local source = Mock.ReadSource("AzerothThreatwarden/Data/ControlNotice.lua")
		for _, name in ipairs({ "Unit.Name", "PlayerNames", "Unit.GUID", "ZoneText", "spellID", "displayText" }) do
			falsy(source:find(name, 1, true), name)
		end
	end)

	it("reads a health of 1 at least while the player lives, and nothing absurd", function()
		set(ON, true)
		local P = Mock.units.Get("player")
		for _, case in ipairs({ { 1, 1000, ", health 1%" }, { 996, 1000, ", health 100%" }, { 994, 1000, ", health 99%" },
			{ 0, 1000, "" }, { 5, 0, "" }, { 1001, 1000, "" }, { -5, 1000, "" } }) do
			rest()
			P.health, P.maxHealth = case[1], case[2]
			cc({ timeRemaining = "nil" })
			eq(sent()[#sent()].text, FIXED .. case[3], case[1] .. "/" .. case[2])
		end
	end)
end)

describe("the channel (SPEC-12 §1.5)", function()
	it("gives every row of the table", function()
		local C = CN().Channel
		for _, place in ipairs({ "none", "party", "raid", "scenario", "pvp", "arena" }) do
			for _, choice in ipairs({ "group", "say" }) do
				for _, r in ipairs({ false, true }) do
					local id = place .. " " .. choice .. " " .. tostring(r)
					deepEq({ C(false, r, place, choice) }, { nil, "alone" }, id)
					local want = r and "RAID" or "PARTY"
					if place == "pvp" or place == "arena" then
						deepEq({ C(true, r, place, choice) }, { nil, "pvp" }, id)
					else
						if choice == "say" and place ~= "none" then want = "SAY" end
						eq(C(true, r, place, choice), want, id)
					end
				end
			end
		end
	end)

	it("is silent when the client does not say where the player is, and never says SAY in doubt", function()
		local C = CN().Channel
		for _, place in ipairs({ Mock.Secret("string"), 5, false }) do
			for _, choice in ipairs({ "group", "say" }) do deepEq({ C(true, false, place, choice) }, { nil, "place" }) end
		end
		deepEq({ C(true, true, nil, "say") }, { nil, "place" })
		eq(C(true, false, "neighborhood", "say"), "PARTY", "a place whose word is not known is no instance")
		deepEq({ C(nil, true, "none", "group") }, { nil, "alone" })
		eq(C(true, nil, "none", "group"), "PARTY")
		eq(C(true, true, "party", "yell"), "RAID", "any other choice is the group")
	end)

	it("is the one of the place in the game", function()
		set(ON, true)
		local places = { { nil, "PARTY", "PARTY" }, { "party", "PARTY", "SAY" }, { "raid", "PARTY", "SAY" },
			{ "scenario", "PARTY", "SAY" }, { "pvp" }, { "arena" } }
		for _, inRaid in ipairs({ false, true }) do
			if inRaid then Mock.group.Set({ raid = true, members = { "mate" } }) end
			for _, place in ipairs(places) do
				Mock.instance.Set(place[1] and { type = place[1] } or nil)
				for i, choice in ipairs({ "group", "say" }) do
					set(CHANNEL, choice)
					rest()
					local before = #sent()
					cc()
					local want = place[i + 1]
					if inRaid and want == "PARTY" then want = "RAID" end
					eq(sent()[before + 1] and sent()[before + 1].channel, want, tostring(place[1]) .. " " .. choice)
				end
			end
		end
	end)

	it("is silent where IsInInstance hides its answer, fails or is missing", function()
		set(ON, true)
		local real = IsInInstance
		for _, fn in ipairs({ function() return Mock.Secret("boolean"), Mock.Secret("string") end,
			function() return true, Mock.Secret("string") end, function() error("no") end, function() end, false }) do
			rest()
			IsInInstance = fn or nil
			cc()
		end
		IsInInstance = real
		eq(Mock.chat.calls, 0)
		eq(CN().stats.place, 5)
		eq(#Mock.errors, 0)
	end)
end)

describe("silence (CN-01, CN-05, CN-06, CN-08)", function()
	it("is the default: a new installation registers nothing and sends nothing", function()
		eq(Mock.ns.Config:Get(ON), false)
		falsy(CN().Listening())
		eq(Mock.Listeners("LOSS_OF_CONTROL_ADDED"), 0)
		eq(Mock.Listeners("ADDON_ACTION_BLOCKED"), 0)
		cc()
		eq(Mock.chat.calls, 0)
		eq(CN().stats.seen, 0)
	end)

	it("comes at once when the setting goes off, also between the event and the frame", function()
		set(ON, true)
		truthy(CN().Listening())
		eq(Mock.Listeners("LOSS_OF_CONTROL_ADDED"), 1)
		Mock.control.Add()
		set(ON, false)
		eq(Mock.Listeners("LOSS_OF_CONTROL_ADDED"), 0)
		frame()
		Mock.Advance(1)
		cc()
		eq(Mock.chat.calls, 0)
		-- off and on again in that same frame: the old one is not sent either
		set(ON, true)
		Mock.control.Add()
		set(ON, false)
		set(ON, true)
		frame()
		eq(Mock.chat.calls, 0)
		Mock.Advance(1)
		cc()
		eq(#sent(), 1)
	end)

	it("with the switch off has no listener, no read, no section, whatever the setting says", function()
		boot(function(M)
			M.features = { ccannounce = false }
			M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { announce = { enabled = true, channel = "say" } } } }
		end)
		eq(Mock.ns.Config:Get(ON), true)
		falsy(CN().Listening())
		for _, event in ipairs({ "LOSS_OF_CONTROL_ADDED", "LOSS_OF_CONTROL_UPDATE", "ADDON_ACTION_BLOCKED" }) do
			eq(Mock.Listeners(event), 0, event)
		end
		cc()
		set(ON, false)
		set(ON, true)
		cc()
		eq(Mock.chat.calls, 0)
		deepEq(Mock.control.read, {})
		falsy(Mock.ns.Diagnostics.Report():find("== CC announcement ==", 1, true))
	end)

	it("with the switch going off under it sends nothing", function()
		set(ON, true)
		Mock.control.Add()
		Mock.ns.Features.ccannounce = false
		frame()
		eq(Mock.chat.calls, 0)
	end)

	it("when alone, dead or a ghost, or when the client does not say", function()
		set(ON, true)
		local P = Mock.units.Get("player")
		local function quiet(why, count)
			rest()
			local before = CN().stats[count]
			cc()
			eq(Mock.chat.calls, 0, why)
			eq(CN().stats[count], before + 1, why)
		end
		Mock.group.Leave()
		quiet("alone", "alone")
		Mock.group.Set({ members = { "mate" } })
		P.dead = true
		quiet("dead", "dead")
		P.dead, P.ghost = false, true
		quiet("a ghost", "dead")
		P.ghost = false
		local real = UnitIsDeadOrGhost
		for _, fn in ipairs({ function() return Mock.Secret("boolean") end, function() error("no") end, function() end,
			function() return 0 end, false }) do
			UnitIsDeadOrGhost = fn or nil
			quiet("not known", "dead")
		end
		UnitIsDeadOrGhost = real
		rest()
		cc()
		eq(#sent(), 1, "and then alive in a group: one")
	end)

	it("when the group is left between the event and the frame", function()
		set(ON, true)
		Mock.control.Add()
		Mock.group.Leave()
		frame()
		eq(Mock.chat.calls, 0)
	end)

	it("in the demo", function()
		set(ON, true)
		truthy(Mock.ns.Demo.Start())
		cc()
		Mock.control.Add()
		eq(Mock.chat.calls, 0)
		Mock.ns.Demo.Stop()
		frame()
		eq(Mock.chat.calls, 0)
		eq(CN().stats.demo, 2)
		-- started between the event and the frame
		rest()
		Mock.control.Add()
		truthy(Mock.ns.Demo.Start())
		frame()
		eq(Mock.chat.calls, 0)
		Mock.ns.Demo.Stop()
	end)

	it("while the chat is closed or its state cannot be read: only `false` lets a message out", function()
		set(ON, true)
		for _, answer in ipairs({ true, "secret", "nil", "number", "error" }) do
			rest()
			Mock.chat.locked = answer
			cc()
			eq(Mock.chat.calls, 0, tostring(answer))
		end
		eq(CN().stats.locked, 1)
		eq(CN().stats.lockUnknown, 4)
		eq(#Mock.errors, 0)
	end)

	it("asks about the chat on the frame of the message, not before", function()
		set(ON, true)
		Mock.control.Add()
		Mock.chat.locked = true
		frame()
		eq(Mock.chat.calls, 0)
	end)

	it("sends nothing later when the chat opens again (no queue)", function()
		set(ON, true)
		Mock.chat.locked = true
		cc()
		Mock.Advance(1)
		cc()
		Mock.chat.locked = false
		Mock.Fire("ENCOUNTER_END", 1, "Boss", 1, 5, 1)
		Mock.Advance(30)
		eq(Mock.chat.calls, 0)
		cc()
		eq(#sent(), 1, "a new crowd control is told")
	end)

	it("does not let the other flag decide: it is true on Forever where messages go through", function()
		set(ON, true)
		for _, answer in ipairs({ true, false, "secret", "error" }) do
			rest()
			local before = #sent()
			Mock.chat.outgoing = answer
			cc()
			eq(#sent(), before + 1, tostring(answer))
		end
	end)

	it("drops a message whose frame comes late, and one with no frame at all", function()
		set(ON, true)
		Mock.control.Add()
		Mock.StepClock(0.6)
		frame()
		eq(Mock.chat.calls, 0)
		eq(CN().stats.late, 1)
		Mock.Advance(1)
		local after = C_Timer.After
		C_Timer.After = nil
		Mock.control.Add()
		C_Timer.After = after
		Mock.Advance(1)
		eq(Mock.chat.calls, 0)
		eq(CN().stats.late, 2)
		cc()
		eq(#sent(), 1)
	end)
end)

describe("the limit (CN-07)", function()
	it("lets 4 messages out in 10 s, drops the fifth and counts it", function()
		set(ON, true)
		for _ = 1, 5 do
			cc()
			Mock.Advance(0.98)
		end
		eq(#sent(), 4)
		eq(CN().stats.limit, 1)
		Mock.Advance(4.5)     -- 9.5 s after the first
		cc()
		eq(#sent(), 4)
		Mock.Advance(1)       -- more than 10 s after the first, one place is free
		cc()
		Mock.Advance(0.6)
		eq(#sent(), 5)
		eq(CN().stats.limit, 2)
	end)
end)

describe("a message the game refuses (CN-09)", function()
	local function stopped(refuse)
		set(ON, true)
		Mock.chat.refuse = refuse
		cc()
		eq(Mock.chat.calls, 1)
		eq(CN().Reason(), "blocked")
		falsy(CN().Listening())
		eq(Mock.Listeners("LOSS_OF_CONTROL_ADDED"), 0)
		Mock.chat.refuse = nil
		rest()
		cc()
		set(ON, false)
		eq(CN().Reason(), "blocked", "the card still says so")
		set(ON, true)
		rest()
		cc()
		Mock.ns.Config:ResetSettings()
		set(ON, true)
		cc()
		eq(Mock.chat.calls, 1, "not one call more")
		eq(CN().stats.sent, 0)
		eq(CN().stats.blocked, 1)
		eq(#Mock.errors, 0)
		Mock.Reload()
		isNil(CN().Reason())
		truthy(CN().Listening())
		cc()
		eq(#sent(), 1, "again after /reload")
	end

	it("stops after ADDON_ACTION_BLOCKED, until /reload", function() stopped("blocked") end)
	it("stops after ADDON_ACTION_FORBIDDEN, until /reload", function() stopped("forbidden") end)
	it("stops after an error, until /reload", function() stopped("error") end)

	it("stops too when the game hides the names of what it blocked during the call", function()
		set(ON, true)
		Mock.chat.refuse = function()
			Mock.Fire("ADDON_ACTION_BLOCKED", Mock.Secret("string"), Mock.Secret("string"))
			return true
		end
		cc()
		eq(CN().Reason(), "blocked")
	end)

	it("stops when the game says it later, by the function's name or without one", function()
		for _, name in ipairs({ "SendChatMessage()", "C_ChatInfo.SendChatMessage()", "UNKNOWN()" }) do
			boot()
			set(ON, true)
			cc()
			Mock.Advance(1)
			Mock.Fire("ADDON_ACTION_BLOCKED", "AzerothThreatwarden", name)
			eq(CN().Reason(), "blocked", name)
			rest()
			cc()
			eq(Mock.chat.calls, 1, name)
		end
	end)

	it("goes on when the blocked action is of another addon or another function", function()
		set(ON, true)
		cc()
		Mock.Fire("ADDON_ACTION_BLOCKED", "SomeOtherAddon", "SendChatMessage()")
		Mock.Fire("ADDON_ACTION_BLOCKED", "AzerothThreatwarden", "UnitFrame:SetAlpha()")
		isNil(CN().Reason())
		rest()
		cc()
		eq(#sent(), 2)
	end)

	it("is not taken by the nameplates for a blocked action of theirs, and theirs still are", function()
		local heard = {}
		Mock.ns.Diagnostics.OnAction(function(kind, ours) heard[#heard + 1] = kind .. " " .. tostring(ours) end)
		set(ON, true)
		Mock.Fire("ADDON_ACTION_BLOCKED", "AzerothThreatwarden", "UnitFrame:SetAlpha()")
		Mock.Fire("ADDON_ACTION_BLOCKED", "SomeOtherAddon", "SendChatMessage()")
		deepEq(heard, { "blocked true", "blocked false" })
		Mock.chat.refuse = "blocked"
		cc()
		eq(CN().Reason(), "blocked")
		eq(#heard, 2)
	end)
end)

describe("a client without it", function()
	for _, path in ipairs({ "C_ChatInfo.SendChatMessage", "C_ChatInfo.InChatMessagingLockdown", "C_ChatInfo", "C_LossOfControl" }) do
		it("says so and stays silent: " .. path, function()
			boot(function(M) M.Remove(path) end)
			eq(CN().Reason(), "client")
			set(ON, true)
			falsy(CN().Listening())
			cc({ quiet = path == "C_LossOfControl" })
			Mock.Fire("LOSS_OF_CONTROL_ADDED", "player", 1)
			frame()
			eq(#sent(), 0)
			contains(Mock.ns.Diagnostics.Report(), "off (client)")
			eq(#Mock.errors, 0)
		end)
	end

	it("says so when the event is refused", function()
		local real = Mock.ns.Compat.UnitEvent
		Mock.ns.Compat.UnitEvent = function() return nil, "error" end
		set(ON, true)
		Mock.ns.Compat.UnitEvent = real
		eq(CN().Reason(), "client")
		falsy(CN().Listening())
	end)
end)

describe("what it leaves behind (CN-10)", function()
	it("saves nothing and emits nothing on the Bus", function()
		set(ON, true)
		local before = Mock.ns.Config.Copy(AzerothThreatwardenDB)
		local emitted = {}
		local real = Mock.ns.Bus.Emit
		Mock.ns.Bus.Emit = function(event, ...) emitted[#emitted + 1] = event return real(event, ...) end
		cc({ readable = true, locType = "STUN", timeRemaining = 3 })
		Mock.ns.Bus.Emit = real
		deepEq(emitted, {})
		deepEq(AzerothThreatwardenDB, before)
		Mock.Reload()
		eq(CN().stats.seen, 0)
	end)

	it("gives /atw debug counts and fixed words only", function()
		set(ON, true)
		cc({ priority = 3 })
		Mock.Advance(1)
		cc({ displayType = 1, priority = 5 })
		Mock.Advance(1)
		cc({ readable = true, locType = "SLEEP", timeRemaining = 3, displayText = "Sleep of the Dead", spellID = 700 })
		local report = Mock.ns.Diagnostics.Report()
		contains(report, "== CC announcement ==\non · group · seen 3 · joined 0 · sent 2 · not shown 1 · not readable 0\n")
		contains(report, "type secret 2 · time secret 2 · health secret 0 · display 1: 1, 2: 2 · priority 1: 1, 3: 1, 5: 1 "
			.. "· types not in the table SLEEP: 1")
		contains(report, "chat locked false · outgoing flag true")
		for _, word in ipairs({ "Sleep of the Dead", "700", FIXED }) do falsy(report:find(word, 1, true), word) end
		set(ON, false)
		contains(Mock.ns.Diagnostics.Report(), "== CC announcement ==\noff (setting) · group")
	end)

	it("keeps the counts of the values bounded", function()
		set(ON, true)
		for i = 1, 30 do
			cc({ priority = i, displayType = 0 })
			Mock.Advance(1)
		end
		local n = 0
		for _ in pairs(CN().stats.priority) do n = n + 1 end
		eq(n, 8)
	end)
end)

describe("the cost (SPEC-12 §1.7)", function()
	it("is nothing while idle and at most 5 000 instructions for a crowd control", function()
		set(ON, true)
		set(CHANNEL, "say")
		Mock.instance.Set({ type = "party" })
		Mock.group.Set({ raid = true, members = { "mate" } })
		cc()
		rest()
		eq(Mock.ns.Work.Jobs():Count(), 0)
		falsy(Mock.ns.Scheduler.IsRunning("ccannounce"))
		-- the mean of 20, with the same step as the other budgets (a small step counts the counter's own work too)
		local function instructions(unit, index)
			local total = 0
			for _ = 1, 20 do
				rest()
				total = total + T.instructions(function()
					Mock.Fire("LOSS_OF_CONTROL_ADDED", unit, index)
					Mock.ns.Work.Later(function() end)
					frame()
				end)
			end
			return total / 20
		end
		-- the mock's own work: the event of another unit, and a frame, without the addon
		local mock = instructions("party1", 1)
		local worst = 0
		for _, def in ipairs({ {}, { readable = true, locType = "PACIFYSILENCE", timeRemaining = 4.5 } }) do
			def.quiet = true
			worst = math.max(worst, instructions("player", Mock.control.Add(def)) - mock)
		end
		T.log("one crowd control, event and message: " .. worst .. " instructions (the mock's frame: " .. mock .. ")")
		eq(#sent(), 41)
		truthy(worst <= 2230, worst)   -- M28.3, the mock not counted: 5 000; main 4 595 -> now 1 825
	end)
end)
