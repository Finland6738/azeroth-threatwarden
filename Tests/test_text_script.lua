-- Core/TextScript.lua (ADR 0035, SPEC-08 §11.2 LOC-12): which script's font draws a text. Plain ASCII, the Latin that Outfit
-- draws, the letters only Noto Sans has (Romanian, Vietnamese, Greek, Cyrillic), kana, Hangul, Han, the mixes, the empty
-- and malformed texts, a secret value, the bounded cache and the cost. The names are invented.

local function TS() return Mock.ns.TextScript end
local function Of(text, limit) return TS().Of(text, limit) end

-- Every name below is the shape a character has on Forever: Name-Surname-Realm (#189).
local CASES = {
	-- plain Latin: Outfit
	{ "ASCII", "Gorrak", "latin" },
	{ "the Forever form", "Bram-Kessel-Thornwick", "latin" },
	{ "a name with a space and a digit", "Loose imp 2", "latin" },
	{ "Latin-1", "Zoë-Ørsted-Argent", "latin" },
	{ "French and Spanish", "Étienne Núñez Çelik", "latin" },
	{ "Polish, which Outfit has", "Łukasz Żółć Węgorz Śmiały", "latin" },
	{ "Czech, which Outfit has", "Žluťoučký Řehoř", "latin" },
	{ "Turkish", "Şükrü Ağa", "latin" },
	{ "the typographic marks Outfit has", "“Bram” — ‘Kor’ … 5 €", "latin" },
	-- what Outfit lacks and Noto Sans has
	{ "Romanian comma letters", "Ștefan Țepeș", "noto" },
	{ "Vietnamese", "Nguyễn Văn Ðạt", "noto" },
	{ "Greek", "Αλέξανδρος", "noto" },
	{ "Cyrillic", "Владимир", "noto" },
	{ "Ukrainian", "Ґалина Їжак", "noto" },
	{ "Cyrillic in the Forever form", "Игорь-Иванов-Аргент", "noto" },
	{ "an extended Latin letter", "Ŝanĝo", "noto" },
	{ "Latin and Cyrillic in one name", "Ivan Иван", "noto" },
	-- the three CJK scripts
	{ "katakana", "ヴァリアン", "kana" },
	{ "hiragana", "さくら", "kana" },
	{ "kana with the long-sound mark", "ブラッドー", "kana" },
	{ "simplified Han", "雷霆之王", "han" },
	{ "traditional Han", "龍騰", "han" },
	{ "Han with ASCII", "Bram 老虎", "han" },
	{ "Hangul", "김철수", "hangul" },
	{ "Hangul in the Forever form", "김철수-박-서버", "hangul" },
	{ "Hangul with ASCII", "Ivan김", "hangul" },
	{ "CJK punctuation alone", "「」", "han" },
	-- mixes: the first of Hangul, kana with Han, kana, Han, noto, latin wins
	{ "kana with Han", "田中ヴ", "kanahan" },
	{ "Hangul with Han (hanja)", "金철수", "hangul" },
	{ "Hangul with kana", "김さ", "hangul" },
	{ "Hangul with Cyrillic", "김철수 Иван", "hangul" },
	{ "Han with Cyrillic", "老虎 Иван", "han" },
	{ "kana with Cyrillic", "さくら Иван", "kana" },
	{ "Cyrillic with an emoji (no font has it)", "Иван \240\159\152\128", "noto" },
	-- nothing drawable: neutral, the present font stays
	{ "Arabic", "محمد", "latin" },
	{ "Hebrew", "דוד", "latin" },
	{ "Thai", "สมชาย", "latin" },
	{ "an emoji alone", "\240\159\152\128", "latin" },
	{ "Arabic with Cyrillic", "محمد Иван", "noto" },
	{ "the empty text", "", "latin" },
}

describe("the script of a text", function()
	for _, case in ipairs(CASES) do
		it(case[1] .. " is " .. case[3], function()
			eq(Of(case[2]), case[3], case[2])
		end)
	end

	it("answers the same for the same text, from the cache", function()
		for _ = 1, 3 do
			eq(Of("Владимир"), "noto"); eq(Of("김철수"), "hangul"); eq(Of("Gorrak"), "latin")
		end
	end)

	it("answers latin for what is not a readable string", function()
		eq(Of(nil), "latin"); eq(Of(12), "latin"); eq(Of({}), "latin"); eq(Of(true), "latin")
	end)

	it("never inspects a secret value: it answers latin and raises nothing", function()
		local secret = Mock.Secret("string")
		eq(Of(secret), "latin")
		falsy(TS().IsPlain(secret))
		eq(#Mock.errors, 0)
	end)
end)

describe("a text that is not valid UTF-8 raises nothing", function()
	local BAD = {
		"\255\254", "abc\195", "\228\184", "\240\159", "\240\159\152", "\128\128\128", "\192\128", "\193\191",
		"\237\160\128", "\244\144\128\128", "\248\136\128\128\128", "a\226", "\226\130", "\226\130\172\226",
		string.rep("\255", 300), string.rep("\195", 99) .. "\195(",
	}
	for i, text in ipairs(BAD) do
		it("the malformed text " .. i, function()
			local ok, script = pcall(Of, text)
			truthy(ok, tostring(script))
			truthy(script == "latin" or script == "noto" or script == "han" or script == "hangul", tostring(script))
		end)
	end

	it("reads the good letters around a bad byte", function()
		eq(Of("\255 Игорь"), "noto")
		eq(Of("Игорь\255"), "noto")
		eq(Of("김\195철수"), "hangul")
		eq(Of("Gorrak\255"), "latin")
	end)

	it("reads no further than READ_MAX bytes, or than the limit it is given", function()
		local far = string.rep("a", TS().READ_MAX + 10) .. "Игорь"
		eq(Of(far), "latin")
		eq(Of(far, #far), "noto")
		-- the answer of a read with a limit is not kept
		eq(Of(far), "latin")
	end)
end)

describe("the ranges of the table", function()
	it("are sorted, do not overlap and name known classes", function()
		local known = { latin = true, noto = true, kana = true, hangul = true, han = true, cjk = true }
		local last, p = 127, TS().PACKED
		eq(#p % 7, 0)
		for i = 1, #p, 7 do
			local f1, f2, f3, l1, l2, l3, class = p:byte(i, i + 6)
			local first, lastOf = f1 * 65536 + f2 * 256 + f3, l1 * 65536 + l2 * 256 + l3
			truthy(first <= lastOf, first)
			truthy(first > last, "overlap at " .. first)
			truthy(known[TS().CLASSES[class]], class)
			last = lastOf
		end
	end)

	it("give the class of a code point", function()
		eq(TS().ClassOf(0xE9), "latin"); eq(TS().ClassOf(0x219), "noto"); eq(TS().ClassOf(0x416), "noto")
		eq(TS().ClassOf(0x30AB), "kana"); eq(TS().ClassOf(0xAC00), "hangul"); eq(TS().ClassOf(0x4E2D), "han")
		eq(TS().ClassOf(0x20001), "han"); eq(TS().ClassOf(0x3001), "cjk")
		isNil(TS().ClassOf(0x627)); isNil(TS().ClassOf(0x1F600)); isNil(TS().ClassOf(0x85))
	end)
end)

describe("the cost of the answer", function()
	it("keeps at most CACHE_MAX texts, however many it sees", function()
		TS().Reset()
		for i = 1, TS().CACHE_MAX * 3 + 7 do
			eq(Of("Игорь" .. i), "noto")
			truthy(TS().Cached() <= TS().CACHE_MAX)
		end
		truthy(TS().Cached() > 0)
	end)

	it("does not keep a text longer than KEY_MAX", function()
		TS().Reset()
		Of(string.rep("Ж", TS().KEY_MAX))
		eq(TS().Cached(), 0)
	end)

	it("allocates nothing for the texts it knows, ASCII or not", function()
		local names = { "Gorrak", "Bram-Kessel-Thornwick", "Игорь-Иванов-Аргент", "김철수-박-서버", "雷霆之王", "Zoë", "ヴァリアン" }
		for _, n in ipairs(names) do Of(n) end
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			local before = collectgarbage("count")
			for _ = 1, 2000 do
				for i = 1, #names do Of(names[i]) end
			end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		truthy(grown < 1, "grew by " .. grown .. " KB")
	end)

	it("allocates nothing for a text it reads again after its cache was emptied", function()
		-- the cache is emptied whole when it is full: the texts that come back are read, and still allocate nothing
		local texts = {}
		for i = 1, TS().CACHE_MAX + 5 do texts[i] = "Ён" .. i end
		for _, t in ipairs(texts) do Of(t) end
		for _ = 1, 2 do for _, t in ipairs(texts) do Of(t) end end
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			local before = collectgarbage("count")
			for _ = 1, 4 do for _, t in ipairs(texts) do Of(t) end end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		truthy(grown < 2, "grew by " .. grown .. " KB")
	end)
end)
