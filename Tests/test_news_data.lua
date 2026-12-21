-- AzerothThreatwarden_News: the data (M25.4, SPEC-13 §5; ADR 0009, 0029): the versions it holds and their structure, the texts in
-- all 25 languages with their lengths, the words that are not allowed, the lookup (English when a text is missing), the review
-- marks, the TOC (## X-News-Latest, the order of the files), and what the window will read: News.Offer on the real data.
-- tools/check_news.py makes the same checks on the files and has the made-up mistakes; this test loads the folder as the
-- client does and reads what it registered. The window is M25.5, its destinations' cards are M25.6: here a destination is
-- checked against the cards the Settings view builds.

local MODULE = "AzerothThreatwarden_News"
local FOLDER = MODULE .. "/"
local LIMITS = { T = { 34, 48 }, L = { 60, 90 }, W = { 140, 210 }, S = { 64, 96 } }   -- SPEC-13 §5.2: English, other languages
local WINDOW_KEYS = { "NEWS_TITLE", "NEWS_SUMMARY", "NEWS_SKIPPED", "NEWS_OTHERS", "NEWS_OPEN", "NEWS_TIP_CLOSE", "NEWS_TIP_BACK",
	"NEWS_TIP_NEXT", "NEWS_TIP_DONE" }
local CARDS = { "profile", "combat", "monitor", "focus", "heatmap", "plates", "vigil", "alerts", "signals", "announce", "advice",
	"recording" }

-- The folder as the client loads it: the switch `news` on (the core refuses to join otherwise), then LoadAddOn.
local function client(on)
	return function(M)
		M.features = { news = on }
		M.toc = { AzerothThreatwarden = { Version = "v0.24.0" }, [MODULE] = { Version = "v0.24.0", ["X-News-Latest"] = "0.24.0" } }
	end
end
local News
local function load()
	C_AddOns.LoadAddOn(MODULE)
	News = Mock.moduleNs[MODULE]
	notNil(News and News.ns, "the folder joined the core")
end

local function keyOf(version, id, suffix) return "N" .. version:gsub("%.", "_") .. "_" .. id .. "_" .. suffix end

-- The texts the structure asks for: { key = kind } (kind: T, L, W, S, or false for the words of the window).
local function expected()
	local keys = {}
	for _, key in ipairs(WINDOW_KEYS) do keys[key] = false end
	for _, release in ipairs(News.RELEASES) do
		for _, item in ipairs(release.items) do
			keys[keyOf(release.version, item.id, "T")] = "T"
			keys[keyOf(release.version, item.id, "L")] = "L"
			if (item.steps or 0) > 0 then
				keys[keyOf(release.version, item.id, "W")] = "W"
				for n = 1, item.steps do keys[keyOf(release.version, item.id, tostring(n))] = "S" end
			end
		end
	end
	return keys
end

-- The code points of a UTF-8 text.
local function codes(text)
	local out, i = {}, 1
	while i <= #text do
		local byte = text:byte(i)
		local size = byte < 0x80 and 1 or byte < 0xE0 and 2 or byte < 0xF0 and 3 or 4
		local code = size == 1 and byte or byte % (2 ^ (7 - size))
		for k = 1, size - 1 do code = code * 64 + (text:byte(i + k) % 64) end
		out[#out + 1] = code
		i = i + size
	end
	return out
end

-- The length of SPEC-13 §5.2: a wide character (Chinese, Japanese, Korean) counts two.
local function width(text)
	local n = 0
	for _, code in ipairs(codes(text)) do
		local wide = (code >= 0x1100 and code <= 0x115F) or (code >= 0x2E80 and code <= 0xA4CF) or (code >= 0xAC00 and code <= 0xD7A3)
			or (code >= 0xF900 and code <= 0xFAFF) or (code >= 0xFE30 and code <= 0xFE6F) or (code >= 0xFF00 and code <= 0xFF60)
			or (code >= 0xFFE0 and code <= 0xFFE6)
		n = n + (wide and 2 or 1)
	end
	return n
end

local function compare(a, b)
	return Mock.ns.WhatsNew.Compare(a, b)
end

describe("the versions (SPEC-13 §5.1, §5.4)", function()
	before_boot(client(true))

	it("holds the three latest versions, the newest first, and the one that brings the popup is on top", function()
		load()
		local versions = {}
		for i, release in ipairs(News.RELEASES) do versions[i] = release.version end
		deepEq(versions, { "0.24.0", "0.23.1", "0.23.0" })
	end)

	it("has at most three versions, none twice, each older than the one before", function()
		load()
		truthy(#News.RELEASES <= 3)
		for i = 2, #News.RELEASES do
			truthy(compare(News.RELEASES[i - 1].version, News.RELEASES[i].version) > 0, News.RELEASES[i].version)
		end
	end)

	it("has from zero to four pieces in a version, each with its own id, a known icon and a right detail", function()
		load()
		local icons = {}
		for _, name in ipairs(Mock.ns.Assets.icons) do icons[name] = true end
		local cards = {}
		for _, name in ipairs(CARDS) do cards[name] = true end
		local settings = readFile("AzerothThreatwarden/UI/Settings.lua")
		notNil(settings)
		for _, release in ipairs(News.RELEASES) do
			truthy(#release.items <= 4, release.version)
			local ids = {}
			for _, item in ipairs(release.items) do
				local where = release.version .. " " .. item.id
				falsy(ids[item.id], where .. ": the id is there twice")
				ids[item.id] = true
				truthy(item.id:match("^[A-Z][A-Z0-9]*$"), where)
				truthy(icons[item.icon], where .. ": the icon " .. tostring(item.icon))
				truthy(item.steps == nil or item.steps == 2 or item.steps == 3, where .. ": steps")
				if item.open then
					truthy(item.steps, where .. ": only a detail has a button")
					if item.open ~= "features" then
						local card = item.open:match("^settings:(%w+)$")
						truthy(card and cards[card], where .. ": " .. item.open)
						truthy(settings:find("page.cards[#page.cards + 1] = f." .. card .. "Card", 1, true),
							where .. ": the Settings view has no card " .. tostring(card))
					end
				end
			end
		end
	end)

	it("is the data that Offer reads: every version has pieces, a first opening offers all three", function()
		load()
		for _, release in ipairs(News.RELEASES) do truthy(#release.items > 0, release.version) end
		local list, skipped = News.Offer({ running = "0.24.0", seen = "", byHand = false })
		eq(#list, 3)
		falsy(skipped, "not known what the player had: other versions, not skipped ones")
		eq(list[1].version, "0.24.0")
		local list2, skipped2 = News.Offer({ running = "0.24.0", seen = "0.23.0", byHand = false })
		eq(#list2, 2)
		truthy(skipped2)
		local list3 = News.Offer({ running = "0.23.1", seen = "0.23.0", byHand = false })
		eq(#list3, 1, "a version above the one that runs is ignored")
		eq(list3[1].version, "0.23.1")
	end)

	it("reads its structure from the TOC: Releases before Offer, and the newest version with pieces as X-News-Latest", function()
		load()
		local toc = readFile(FOLDER .. MODULE .. ".toc")
		notNil(toc)
		local releases, offer = toc:find("Data\\Releases.lua", 1, true), toc:find("Data\\Offer.lua", 1, true)
		truthy(releases and offer and releases < offer)
		eq(toc:match("## X%-News%-Latest: (%S+)"), News.RELEASES[1].version)
		for _, code in ipairs(News.Languages()) do
			truthy(toc:find("Locales\\" .. code .. ".lua", 1, true), code .. " is listed")
		end
	end)
end)

describe("the texts in 25 languages (SPEC-13 §5.1, §5.2, ADR 0009)", function()
	before_boot(client(true))

	it("has a file for each language of the core, no more", function()
		load()
		local core = {}
		for _, code in ipairs(Mock.ns.Locale.Choices()) do
			if code ~= "auto" then core[#core + 1] = code end
		end
		table.sort(core)
		eq(#core, 25)
		deepEq(News.Languages(), core)
	end)

	it("has in every language exactly the keys that the data and the window ask for, none empty", function()
		load()
		local want = expected()
		for _, code in ipairs(News.Languages()) do
			local strings = News.Strings(code)
			notNil(strings, code)
			for key in pairs(want) do
				eq(type(strings[key]), "string", code .. " " .. key)
				truthy(strings[key]:match("%S"), code .. " " .. key .. " is empty")
			end
			for key in pairs(strings) do truthy(want[key] ~= nil, code .. ": " .. key .. " is left over") end
		end
	end)

	it("keeps every text within its length, a wide character counting two", function()
		load()
		local want = expected()
		for _, code in ipairs(News.Languages()) do
			for key, kind in pairs(want) do
				if kind then
					local text = News.Strings(code)[key]
					local limit = LIMITS[kind][code == "enUS" and 1 or 2]
					truthy(width(text) <= limit, code .. " " .. key .. ": " .. width(text) .. " of " .. limit)
				end
			end
		end
	end)

	it("has no | , % , line break, curly brace or word of the developers in a text", function()
		load()
		for _, code in ipairs(News.Languages()) do
			for key, text in pairs(News.Strings(code)) do
				for _, bad in ipairs({ "|", "%", "\n", "{", "}", ".lua", "SPEC-", "ADR " }) do
					falsy(text:find(bad, 1, true), code .. " " .. key .. " has " .. bad)
				end
				falsy(text:match("%f[%w]M%d+[%.%d]*%f[%W]"), code .. " " .. key .. " has a step number")
			end
		end
	end)

	it("marks English as the source and every other language as machine-translated until a native speaker reads it", function()
		load()
		eq(News.Review("enUS"), "source")
		for _, code in ipairs(News.Languages()) do
			if code ~= "enUS" then truthy(News.Review(code) == "machine" or News.Review(code) == "reviewed", code) end
		end
		eq(News.Review("xxXX"), nil)
	end)

	it("keeps the news texts out of the core: not one of the keys is in the core's English file", function()
		load()
		local core = Mock.ns.Locale.Strings("enUS")
		for key in pairs(expected()) do falsy(core[key], key) end
	end)
end)

describe("the lookup (SPEC-13 §5.1)", function()
	before_boot(client(true))

	it("answers in the language on screen and, for a text that language lacks, in English, then the key", function()
		load()
		eq(News.Text("NEWS_TITLE"), "What's new")
		eq(News.L.NEWS_TITLE, "What's new")
		eq(News.Text("NO_SUCH_KEY"), "NO_SUCH_KEY")
		Mock.ns.Locale.Apply("itIT")
		eq(Mock.ns.Locale.Active(), "itIT")
		eq(News.Text("NEWS_TITLE"), "Novità")
		Mock.ns.Locale.Apply("elGR")
		truthy(News.Text("NEWS_TITLE") ~= "What's new")
	end)

	it("falls back to English text by text, with nothing taken from another language", function()
		load()
		Mock.ns.Locale.Register("xxXX", { LANGUAGE_NAME = "Xx", LANGUAGE_NAME_EN = "Xx", LANGUAGE_REVIEW = "machine" })
		News.Register("xxXX", { LANGUAGE_REVIEW = "machine" }, function() return { NEWS_TITLE = "XX" } end)
		Mock.ns.Locale.Apply("xxXX")
		eq(Mock.ns.Locale.Active(), "xxXX")
		eq(News.Text("NEWS_TITLE"), "XX")
		eq(News.Text("NEWS_OPEN"), "Open the setting")
		eq(News.Review("xxXX"), "machine")
	end)

	it("builds a language only when it is asked for, and lets go of the others", function()
		load()
		local count = News.Release()
		truthy(count >= 23, "every language but English and the one on screen: " .. count)
		eq(News.Strings("deDE"), nil)
		eq(News.Text("NEWS_TITLE"), "What's new", "English stays")
		eq(News.Release(), 0, "nothing more to let go")
	end)
end)

describe("the cost (SPEC-13 §7)", function()
	before_boot(client(true))

	it("adds nothing to the core: loading the folder adds no table or frame of its own to the core's", function()
		eq(#Mock.errors, 0)
		local before = {}
		for key in pairs(Mock.ns) do before[key] = true end
		C_AddOns.LoadAddOn(MODULE)
		for key in pairs(Mock.ns) do truthy(before[key], "the folder added " .. key .. " to the core") end
		eq(#Mock.errors, 0)
	end)
end)

describe("with the switch off (SPEC-13 §4.3)", function()
	before_boot(client(false))

	it("the folder joins nothing and registers nothing", function()
		C_AddOns.LoadAddOn(MODULE)
		local folder = Mock.moduleNs[MODULE]
		eq(folder.ns, nil)
		eq(folder.RELEASES, nil)
		eq(folder.Text, nil)
		eq(#Mock.errors, 0)
	end)
end)
