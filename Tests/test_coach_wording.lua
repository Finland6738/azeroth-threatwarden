-- The wording rules of SPEC-04 §2.4 (WR-01-WR-07, COA-04, COA-05) on every COACH_*, ALERT_*, REPORT_*, TIMELINE_*,
-- REPLAY_*, ANALYTICS_* and EXPORT_* key (report, timeline, replay, analytics and export also show no hypothesis, REC-11,
-- RPL-03; analytics and export no word of merit or ranking, ANA-01), in enUS and itIT (ADR 0009): no cause, no ability or class (the one advice
-- about spells is the generic "lower ranks", SPEC-09 Q7/Q11), no blame and no call to write to others, may / about for
-- predictions and
-- never "will", short messages, the arguments of each key as Data/CoachRules.lua formats them, and a category for every
-- rule. The list of forbidden words lives here and grows when needed.

before_boot(function(M) M.features = { monitor = true, alerts = true, coach = true } end)

local LANGUAGES = { "enUS", "itIT" }

-- every language whole: after the login only English and the active one are built (SPEC-08 LOC-11)
local function strings(code) Mock.WholeLocales() return AzerothThreatwarden.Locale.Strings(code) end
local function rules() return Mock.ns.CoachRules end

local PREFIXES = { "COACH_", "ALERT_", "REPORT_", "TIMELINE_", "REPLAY_", "ANALYTICS_", "EXPORT_",
	"AGGROLOST_" }

-- Every key of a language that the wording rules cover, sorted.
local function wordingKeys(code)
	local out = {}
	for key in pairs(strings(code)) do
		for _, prefix in ipairs(PREFIXES) do
			if key:sub(1, #prefix) == prefix then out[#out + 1] = key end
		end
	end
	table.sort(out)
	return out
end

-- Cyrillic capitals in small letters (M19.5): string.lower knows none beyond ASCII.
local function lowerCyrillic(s)
	return (s:gsub("\208([\128-\175])", function(c)
		local b = c:byte()
		if b < 144 then return "\209" .. string.char(b + 16) end   -- Ѐ-Џ
		if b < 160 then return "\208" .. string.char(b + 32) end   -- А-П
		return "\209" .. string.char(b - 32)                        -- Р-Я
	end))
end

-- A whole word or phrase, case-insensitive, in a text (letters around it end the match). A phrase in another
-- alphabet (M19.5) ends at a byte that is neither a letter nor part of a letter beyond ASCII. A phrase of Han, kana or
-- hangul (M19.6) has no case and touches the words around it (Chinese and Japanese write no space, Korean adds its
-- particles), so any occurrence counts.
local function has(text, phrase)
	if phrase:find("^[\227-\237]") then return text:find(phrase, 1, true) ~= nil end
	if phrase:find("^[\128-\255]") then
		local lower = lowerCyrillic(text)
		-- only the magic characters are escaped: the host's %p may take a byte of a letter, and "%" before a byte
		-- the host calls a digit would be a capture
		local escaped = lowerCyrillic(phrase):gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
		local pattern = "%f[%w\128-\255]" .. escaped .. "%f[^%w\128-\255]"
		return lower:find(pattern) ~= nil
	end
	local lower = text:lower()
	local pattern = "%f[%w]" .. phrase:lower():gsub("(%p)", "%%%1") .. "%f[%W]"
	return lower:find(pattern) ~= nil
end

-- WR-03 (COA-05): no cause.
local CAUSE = { "because", "due to", "caused by", "after your", "since you", "perché", "a causa di", "per colpa di",
	"dovuto a", "dopo il tuo" }
-- WR-04 (COA-04): no class, no ability, in either language.
local ABILITY = { "Warrior", "Rogue", "Hunter", "Mage", "Priest", "Warlock", "Paladin", "Druid", "Shaman", "Guerriero",
	"Ladro", "Cacciatore", "Mago", "Sacerdote", "Stregone", "Paladino", "Druido", "Sciamano", "Taunt", "Growl", "Feint",
	"Fade", "Cower", "Vanish", "Feign Death", "Soulshatter", "Salvation", "Mocking Blow", "Challenging Shout",
	"Challenging Roar", "Sunder Armor", "Shield Slam", "Righteous Fury", "Defensive Stance", "Bear Form", "Provocazione",
	"Ruggito", "Finta", "Svanire", "Sparizione", "Fingersi Morto", "Salvezza", "Postura Difensiva", "Forma d'Orso",
	"Furia Virtuosa",
	-- M19.4 (SPEC-08 LOC-10): the classes and the threat abilities as the German, French, Spanish and Brazilian clients
	-- name them
	"Krieger", "Schurke", "Jäger", "Magier", "Priester", "Hexenmeister", "Druide", "Schamane", "Spott", "Knurren",
	"Finte", "Verblassen", "Ducken", "Verschwinden", "Totstellen", "Seelenbruch", "Segen der Rettung",
	"Spöttischer Schlag", "Herausforderungsruf", "Herausforderndes Gebrüll", "Rüstung zerreißen", "Schildschlag",
	"Zorn der Gerechtigkeit", "Verteidigungshaltung", "Bärengestalt",
	"Guerrier", "Voleur", "Chasseur", "Prêtre", "Démoniste", "Chaman", "Provocation", "Grondement", "Feinte", "Oubli",
	"Dérobade", "Disparition", "Feindre la mort", "Brise-âme", "Bénédiction de salut", "Coup railleur", "Cri de défi",
	"Rugissement provocateur", "Fracasser armure", "Heurt de bouclier", "Fureur vertueuse", "Posture défensive",
	"Forme d'ours",
	"Guerrero", "Pícaro", "Cazador", "Brujo", "Paladín", "Druida", "Chamán", "Provocar", "Gruñido", "Amago",
	"Desvanecerse", "Esfumarse", "Fingir muerte", "Despedazar alma", "Bendición de salvación", "Golpe burlón",
	"Grito desafiante", "Rugido desafiante", "Hender armadura", "Embate con escudo", "Furia recta", "Actitud defensiva",
	"Forma de oso",
	"Guerreiro", "Ladino", "Caçador", "Bruxo", "Xamã", "Rosnado", "Desvanecer", "Encolher", "Sumir", "Fingir de Morto",
	"Despedaçar Alma", "Bênção da Salvação", "Golpe Zombeteiro", "Brado Desafiador", "Fender Armadura",
	"Batida com Escudo", "Fúria Justa", "Forma de Urso",
	-- M19.5: as the Russian client names them (Ukrainian, Greek, Vietnamese and Indonesian have no client)
	"Воин", "Разбойник", "Охотник", "Маг", "Жрец", "Чернокнижник", "Паладин", "Друид", "Шаман", "Насмешка", "Рык",
	"Ложный выпад", "Уход в тень", "Попятиться", "Исчезновение", "Притвориться мертвым", "Раскол души",
	"Благословение спасения", "Дразнящий удар", "Вызывающий крик", "Вызывающий рев", "Раскол брони",
	"Мощный удар щитом", "Праведное неистовство", "Оборонительная стойка", "Облик медведя",
	-- M19.6: as the Simplified Chinese, Traditional Chinese and Korean clients name them (Japanese has no client)
	"战士", "潜行者", "盗贼", "猎人", "法师", "牧师", "术士", "圣骑士", "德鲁伊", "萨满祭司", "嘲讽", "低吼", "佯攻",
	"渐隐术", "畏缩", "消失", "假死", "灵魂碎裂", "拯救祝福", "惩戒痛击", "挑战怒吼", "挑战咆哮", "破甲攻击",
	"盾牌猛击", "正义之怒", "防御姿态", "熊形态",
	"戰士", "盜賊", "獵人", "法師", "牧師", "術士", "聖騎士", "德魯伊", "薩滿", "嘲諷", "漸隱術", "畏縮",
	"靈魂碎裂", "懲戒痛擊", "挑戰怒吼", "挑戰咆哮", "破甲攻擊", "盾牌猛擊", "防禦姿態",
	"전사", "도적", "사냥꾼", "마법사", "사제", "흑마법사", "성기사", "드루이드", "주술사", "도발", "포효", "교란",
	"소실", "웅크리기", "소멸", "죽은 척하기", "영혼 분쇄", "구원의 축복", "조롱의 일격", "도전의 외침",
	"도전의 포효", "방어구 가르기", "방패 밀쳐내기", "정의의 격노", "방어 태세", "곰 변신" }
-- WR-05: no blame, no call to write or warn.
local BLAME = { "stole", "steal", "pulled", "fault", "blame", "chat", "tell", "warn them", "rubato", "colpa", "avvisa",
	"scrivi" }
-- WR-01: never a certainty about the future.
local CERTAIN = { "will", "is going to", "sta per", "succederà" }

-- The arguments of a text as the letters of CoachRules.KEYS: %s -> "s", %d -> "d", %.1f -> "f".
local function argsOf(text)
	local out = {}
	for p in text:gsub("%%%%", ""):gmatch("%%[%.%d]*[sdf]") do
		local kind = p:sub(-1)
		out[#out + 1] = kind == "f" and "f" or kind
	end
	return table.concat(out)
end

describe("the words of the Coach and of the alerts (SPEC-04 §2.4)", function()
	for _, code in ipairs(LANGUAGES) do
		it("never name a cause, an ability or a class, never blame (WR-03, WR-04, WR-05, " .. code .. ")", function()
			local keys = wordingKeys(code)
			truthy(#keys >= 49, "keys: " .. #keys)
			for _, key in ipairs(keys) do
				local text = strings(code)[key]
				for _, list in ipairs({ CAUSE, ABILITY, BLAME }) do
					for _, word in ipairs(list) do
						-- Y2 says the pet may have *pulled*: of the pet, with no blame for the player (WR-20)
						if not (word == "pulled" and key == "COACH_PET_PULLED") then
							falsy(has(text, word), code .. " " .. key .. ": " .. word)
						end
					end
				end
			end
		end)

		it("say may and about for predictions, never will (WR-01, " .. code .. ")", function()
			local may = code == "enUS" and { "may" } or { "potresti", "potrebbe" }
			local about = code == "enUS" and "about %d s" or "circa %d s"
			for _, key in ipairs(wordingKeys(code)) do
				local text = strings(code)[key]
				for _, word in ipairs(CERTAIN) do falsy(has(text, word), code .. " " .. key .. ": " .. word) end
				if text:find("%%d s%f[%A]") then contains(text, about, code .. " " .. key) end
			end
			for key in pairs(rules().PREDICTED) do
				local text, found = strings(code)[key], false
				for _, word in ipairs(may) do found = found or has(text, word) end
				-- a predicted rule says it in its message or its reason (D3's message is an invitation)
				if not found and key == "COACH_RISING" then
					text = strings(code).COACH_WHY_TREND
					for _, word in ipairs(may) do found = found or has(text, word) end
				end
				truthy(found, code .. " " .. key)
			end
			for _, key in ipairs({ "ALERT_WARNING_PREDICTED" }) do
				local text, found = strings(code)[key], false
				for _, word in ipairs(may) do found = found or has(text, word) end
				truthy(found, code .. " " .. key)
			end
		end)
	end

	-- SPEC-09 Q7 and Q11, the owner's decision of 2026-11-26: the damage dealer and the healer are told what to do (ease
	-- off with fewer casts or lower ranks at Warning, stop for a moment at Danger); "lower ranks" is the one advice about
	-- spells WR-04 allows, generic: never a rank number, never a spell; a tank is never told to stop or ease off.
	local ACTION = {
		enUS = { ease = "ease off", ranks = "lower ranks", damage = "stop damage", healing = "stop healing" },
		itIT = { ease = "rallenta", ranks = "rank più bassi", damage = "smetti di fare danni", healing = "smetti di curare" },
	}
	-- A phrase in a text, ignoring the case of ASCII letters only (string.lower would change the bytes of "ù").
	local function says(text, phrase)
		local function low(x) return (x:gsub("[A-Z]", string.lower)) end
		return low(text):find(low(phrase), 1, true) ~= nil
	end
	local STOP = { "stop", "ease off", "pause", "smetti", "fermati", "rallenta", "interrompi" }
	local TANK_KEYS = { "ALERT_WARNING_TANK", "ALERT_DANGER_TANK", "ALERT_MARGIN_WARNING", "ALERT_MARGIN_WARNING_STATE",
		"ALERT_MARGIN_DANGER", "ALERT_MARGIN_DANGER_STATE", "ALERT_BEHIND", "ALERT_LOST", "ALERT_MOB_AGGRO",
		"ALERT_MOB_CLOSE", "ALERT_MOB_NO_TANK" }

	for _, code in ipairs(LANGUAGES) do
		it("tell the damage dealer and the healer what to do at Warning and Danger (Q7, " .. code .. ")", function()
			local L, A = strings(code), ACTION[code]
			for _, key in ipairs({ "ALERT_WARNING", "COACH_WARNING", "COACH_WARNING_HEALER" }) do
				truthy(says(L[key], A.ease), code .. " " .. key)
				truthy(says(L[key], A.ranks), code .. " " .. key)
			end
			for _, key in ipairs({ "ALERT_DANGER", "COACH_DANGER" }) do truthy(says(L[key], A.damage), code .. " " .. key) end
			for _, key in ipairs({ "ALERT_DANGER_HEALER", "COACH_DANGER_HEALER" }) do
				truthy(says(L[key], A.healing), code .. " " .. key)
			end
			-- the state-only forms say what is known, without numbers
			for _, key in ipairs({ "ALERT_WARNING_STATE", "COACH_WARNING_STATE" }) do
				eq(argsOf(L[key]), "", code .. " " .. key)
			end
		end)

		it("speak of ranks only as generic lower ranks, never a number, and never tell a tank to stop (" .. code .. ")",
			function()
			local L, A = strings(code), ACTION[code]
			for _, key in ipairs(wordingKeys(code)) do
				local text = L[key]
				if has(text, "rank") or has(text, "ranks") then
					truthy(says(text, A.ranks), code .. " " .. key .. ": only generic lower ranks")
				end
				falsy(says(text, "rank %") or text:lower():find("ranks?%s*%d"), code .. " " .. key .. ": a rank number")
				falsy(has(text, "grado") or has(text, "gradi"), code .. " " .. key)
			end
			for _, key in ipairs(TANK_KEYS) do
				for _, word in ipairs(STOP) do falsy(has(L[key], word), code .. " " .. key .. ": " .. word) end
			end
			for key, text in pairs(L) do
				if key:find("^COACH_TANK_") then
					for _, word in ipairs(STOP) do falsy(has(text, word), code .. " " .. key .. ": " .. word) end
				end
			end
		end)
	end

	-- SPEC-08 LOC-04: COA-04 holds in every language present, whichever they are. A class or an ability keeps its
	-- English name often enough for that list to serve every language (a language adds its own words to ABILITY above);
	-- the one advice about spells names no number, so no COACH_ or ALERT_ string holds a digit of its own.
	local function coa04(words)
		local problems = {}
		for key, text in pairs(words) do
			if key:sub(1, 6) == "COACH_" or key:sub(1, 6) == "ALERT_" then
				for _, word in ipairs(ABILITY) do
					if has(text, word) then problems[#problems + 1] = key .. ": " .. word end
				end
				-- [0-9], not %d: on Windows %d also matches a byte of an accented letter ("più")
				if text:gsub("%%[%.%d]*%a", ""):find("[0-9]") then problems[#problems + 1] = key .. ": a number" end
			end
		end
		table.sort(problems)
		return problems
	end

	it("name no class, ability or rank number in any language present (COA-04, LOC-04)", function()
		local seen = 0
		for _, code in ipairs(Mock.ns.Config.LANGUAGES) do
			if code ~= "auto" then
				seen = seen + 1
				deepEq(coa04(strings(code)), {}, code)
			end
		end
		truthy(seen >= 2)
		deepEq(coa04({ COACH_X = "Taunt!", ALERT_X = "Rang 3", ALERT_Y = "%d %% (%.1f)", OTHER = "Mage 3" }),
			{ "ALERT_X: a number", "COACH_X: Taunt" })
	end)

	-- M15.5, SPEC-10 §15.7: the short forms above a plate's name. WR-03, WR-04 and WR-05 are checked above with every
	-- COACH_ key; here their table and their own limits.
	local function words(text)
		local n = 0
		for _ in text:gmatch("%S+") do n = n + 1 end
		return n
	end
	local NO_FORM = { COACH_TANK_SAFE = true, COACH_SAFE = true, COACH_SAFE_STATE = true, COACH_TANK_DROP = true,
		COACH_TANK_DROP_RAW = true, COACH_INSUFFICIENT = true, COACH_PET_PULLED = true }   -- Y2 does not say which mob

	it("give every message of the strip a short form or the reason it has none", function()
		local R = rules()
		local expected = 0
		for _, list in ipairs({ R.MESSAGES, R.SIGNAL_MESSAGES, R.TACTIC_MESSAGES, R.SIGN_MESSAGES }) do
			for _, key in ipairs(list) do
				expected = expected + 1
				if NO_FORM[key] then eq(R.SHORT[key], false, key)
				else matches(tostring(R.SHORT[key]), "^COACH_SHORT_", key) end
			end
		end
		local n = 0
		for _ in pairs(R.SHORT) do n = n + 1 end
		eq(n, expected, "no entry for a message that does not exist")
	end)

	for _, code in ipairs(LANGUAGES) do
		it("keep the short forms to three words, no number and no name (" .. code .. ")", function()
			local L = strings(code)
			for message, key in pairs(rules().SHORT) do
				if key then
					local text = L[key]
					truthy(text, code .. " " .. key)
					truthy(words(text) <= 3, code .. " " .. key .. ": " .. text)
					eq(argsOf(text), "", code .. " " .. key)
					falsy(text:find("[0-9]"), code .. " " .. key)
					falsy(has(text, "taunt") or has(text, "provoca"), code .. " " .. key)
				end
				if key and message:find("^COACH_TANK_") then
					for _, word in ipairs(STOP) do falsy(has(L[key], word), code .. " " .. key .. ": " .. word) end
				end
			end
		end)

		it("say may where a short form predicts and probably where it supposes (" .. code .. ")", function()
			local L, R = strings(code), rules()
			local may = code == "enUS" and { "may" } or { "potresti", "potrebbe", "potrebbero" }
			local probably = code == "enUS" and "probably" or "probabilmente"
			local function saysAny(text, list)
				for _, word in ipairs(list) do
					if has(text, word) then return true end
				end
				return false
			end
			for _, message in ipairs({ "COACH_TANK_OVERTAKE", "COACH_TANK_OVERTAKE_MOB", "COACH_RISING_HEALER" }) do
				truthy(R.PREDICTED[message] or R.SIGNAL_PREDICTED[message], message)
				truthy(saysAny(L[R.SHORT[message]], may), code .. " " .. message)
			end
			-- D3's short form for the damage dealer is an invitation, as its message: the strip's reason says may (WR-01)
			falsy(saysAny(L.COACH_SHORT_RISING, may))
			for message, key in pairs(R.SHORT) do
				if key then
					eq(has(L[key], probably), R.SIGNAL_HYPOTHESIS[message] == true, code .. " " .. key)
				end
			end
		end)
	end

	it("keep the messages within 60 characters in English with the longest arguments (WR-06)", function()
		local L = strings("enUS")
		local keys = {}
		for _, key in ipairs(rules().MESSAGES) do keys[#keys + 1] = key end
		for _, key in ipairs(Mock.ns.Alerts.MESSAGES) do keys[#keys + 1] = key end
		for _, key in ipairs(rules().SIGNAL_MESSAGES) do keys[#keys + 1] = key end   -- M12.3, WR-06
		for _, key in ipairs(rules().SIGN_MESSAGES) do keys[#keys + 1] = key end     -- M20.2, WR-06
		for _, key in ipairs(keys) do
			local text = L[key]:gsub("%%s", "Abcdefghijkl"):gsub("%%d", "100"):gsub("%%%%", "%%")
			truthy(#text <= 60, key .. " is " .. #text .. " characters: " .. text)
		end
	end)

	-- SPEC-07 §2.5 (M7.4): the alerts about other mobs, their arguments and, since the player may be holding the mob
	-- when its own alert comes, no "close" and no "about to" in the player's own words.
	it("have the ALERT_MOB_* keys in both languages with their arguments, and claim no more than what is read", function()
		local ARGS = { ALERT_MOB_AGGRO = "s", ALERT_MOB_CLOSE = "s", ALERT_MOB_NO_TANK = "", ALERT_MOB_SELF = "",
			ALERT_WHY_MOB = "", ALERT_WHY_MOB_NO_TANK = "" }
		local seen = 0
		for _, key in ipairs(Mock.ns.Alerts.MESSAGES) do
			if key:sub(1, 10) == "ALERT_MOB_" then seen = seen + 1 end
		end
		eq(seen, 4)
		for _, code in ipairs(LANGUAGES) do
			local L = strings(code)
			for key, args in pairs(ARGS) do
				notNil(L[key], code .. " " .. key)
				eq(argsOf(L[key]), args, code .. " " .. key)
			end
			for _, word in ipairs({ "close", "about to", "vicino" }) do
				falsy(says(L.ALERT_MOB_SELF, word), code .. " ALERT_MOB_SELF: " .. word)
			end
			for _, key in ipairs({ "ALERT_MOB_AGGRO", "ALERT_MOB_CLOSE", "ALERT_MOB_NO_TANK", "ALERT_MOB_SELF" }) do
				notNil(Mock.ns.Alerts.REASONS[key], key)
			end
		end
	end)

	it("have every key in both languages with the arguments CoachRules formats (ADR 0009)", function()
		local KEYS = rules().KEYS
		for _, code in ipairs(LANGUAGES) do
			local L = strings(code)
			for key, spec in pairs(KEYS) do
				local text = L[key]
				notNil(text, code .. " " .. key)
				eq(argsOf(text), spec:gsub("c", "s"), code .. " " .. key)
			end
			for _, key in ipairs(wordingKeys(code)) do
				if key:find("^COACH_") then notNil(KEYS[key], "a COACH_ key no rule formats: " .. key) end
			end
		end
		for _, key in ipairs(rules().MESSAGES) do notNil(KEYS[key], key) end
	end)

	it("give every rule a category and a priority, and only predictions a predicted base (WR-07)", function()
		local seen = {}
		for _, list in ipairs({ rules().TANK, rules().OTHER }) do
			local last = math.huge
			for _, rule in ipairs(list) do
				truthy(rule.priority < last, rule.id .. " in order of priority")
				last = rule.priority
				truthy(rule.base == "detected" or rule.base == "calculated" or rule.base == "estimated"
					or rule.base == "predicted" or rule.base == "hypothesis", rule.id)
				truthy(rule.cooldown == 0 or rule.cooldown == 8 or rule.cooldown == 15 or rule.cooldown == 30, rule.id)
				seen[rule.id] = rule.base
			end
		end
		eq(seen.T4, "predicted")
		eq(seen.D3, "predicted")
		eq(seen.T8, "predicted")      -- M12.3, WR-11: a prediction about another mob
		eq(seen.T9, "hypothesis")
		eq(seen.D7, "hypothesis")
		eq(seen.Y1, "hypothesis")     -- M20.2, WR-19: a hypothesis about what a humanoid or the pet does
		eq(seen.Y2, "hypothesis")
		eq(seen.Y3, "detected")
		for id, base in pairs(seen) do
			if id ~= "T4" and id ~= "D3" and id ~= "T8" then truthy(base ~= "predicted", id) end
			if id ~= "T9" and id ~= "D7" and id ~= "Y1" and id ~= "Y2" then truthy(base ~= "hypothesis", id) end
		end
		eq(rules().A1.base, false)
		for _, code in ipairs(LANGUAGES) do
			for _, word in ipairs({ "CAT_DETECTED", "CAT_CALCULATED", "CAT_ESTIMATED", "CAT_PREDICTED", "CAT_HYPOTHESIS",
				"CONF_HIGH", "CONF_MEDIUM", "STRIP_BASIS_ONLY" }) do
				notNil(strings(code)[word], code .. " " .. word)
			end
		end
	end)

	it("shows no hypothesis in the report, the timeline and the replay (REC-11, RPL-03)", function()
		local HYPOTHESIS = { "probably", "likely", "maybe", "perhaps", "possibly", "seems", "forse", "probabilmente",
			"possibilmente", "sembra", "may", "might", "potrebbe", "potresti" }
		local atLeast = { REPORT_ = 80, TIMELINE_ = 80, REPLAY_ = 40, ANALYTICS_ = 40, EXPORT_ = 35 }
		for _, code in ipairs(LANGUAGES) do
			for prefix, minimum in pairs(atLeast) do
				local count = 0
				for key, text in pairs(strings(code)) do
					if key:sub(1, #prefix) == prefix then
						count = count + 1
						for _, word in ipairs(HYPOTHESIS) do falsy(has(text, word), code .. " " .. key .. ": " .. word) end
					end
				end
				truthy(count > minimum, code .. " " .. prefix .. " keys: " .. count)
			end
		end
	end)

	-- ANA-01 (SPEC-06 §1.1): Analytics describes, it never ranks people, judges or declares a trend between fights.
	local MERIT = { "best", "worst", "better", "worse", "good", "bad", "great", "poor", "excellent", "perfect",
		"improving", "improved", "getting worse", "well done", "mistake", "top", "ranking", "rank", "winner", "loser",
		"migliore", "peggiore", "meglio", "peggio", "bravo", "brava", "bene", "male", "ottimo", "pessimo", "perfetto",
		"migliorato", "peggiorato", "miglioramento", "peggioramento", "errore", "sbaglio", "classifica", "vincitore" }

	it("never rank, judge or declare a trend in the words of Analytics and the export (ANA-01)", function()
		for _, code in ipairs(LANGUAGES) do
			local count = 0
			for key, text in pairs(strings(code)) do
				if key:sub(1, #"ANALYTICS_") == "ANALYTICS_" or key:sub(1, #"EXPORT_") == "EXPORT_" then
					count = count + 1
					for _, list in ipairs({ MERIT, BLAME }) do
						for _, word in ipairs(list) do falsy(has(text, word), code .. " " .. key .. ": " .. word) end
					end
				end
			end
			truthy(count >= 40, code .. " ANALYTICS_ keys: " .. count)
		end
		truthy(has("This was the best pull", "best"))
		falsy(has("Bestow", "best"))
	end)

	-- AL-02, AL-03, AL-06 (SPEC-05 §11.2, M10.3): the card of an aggro loss never says why, never blames, and the one
	-- note that supposes anything says "may" and that the recording does not know which of the two.
	local AGGRO = { "because", "after your", "due to", "taunt", "resist", "resisted", "stole", "pulled", "fault", "blame",
		"should", "should have", "tank lost", "gained", "perché", "dopo il tuo", "provocazione", "provocato", "resistito",
		"rubato", "colpa", "avresti dovuto", "dovevi", "dovresti", "ha tirato" }

	it("keep the Aggro lost card to what was recorded: the cause not known, no cause and no blame (AL-02, AL-03)", function()
		eq(strings("enUS").AGGROLOST_CAUSE, "The cause is not known.")
		eq(strings("itIT").AGGROLOST_CAUSE, "La causa non è nota.")
		for _, code in ipairs(LANGUAGES) do
			local count = 0
			for key, text in pairs(strings(code)) do
				if key:sub(1, 10) == "AGGROLOST_" then
					count = count + 1
					for _, word in ipairs(AGGRO) do falsy(has(text, word), code .. " " .. key .. ": " .. word) end
				end
			end
			truthy(count >= 70, code .. " AGGROLOST_ keys: " .. count)
		end
	end)

	it("say may only in the note on the relative percentages, and show the trend as an estimate (AL-06)", function()
		local NOTE = { AGGROLOST_RELATIVE = true, AGGROLOST_RELATIVE_UNKNOWN = true }
		local may = { enUS = "may", itIT = "può" }
		local HYPOTHESIS = { "probably", "likely", "maybe", "perhaps", "possibly", "seems", "might", "forse",
			"probabilmente", "sembra", "potrebbe", "potresti" }
		for _, code in ipairs(LANGUAGES) do
			local L = strings(code)
			for key, text in pairs(L) do
				if key:sub(1, 10) == "AGGROLOST_" then
					for _, word in ipairs(HYPOTHESIS) do falsy(has(text, word), code .. " " .. key .. ": " .. word) end
					eq(says(text, " " .. may[code] .. " "), NOTE[key] == true, code .. " " .. key)
				end
			end
			eq(L.AGGROLOST_TREND:sub(1, 1), "~", code)
		end
	end)

	it("finds the forbidden words it looks for (the checks themselves)", function()
		truthy(has("Use Taunt now", "Taunt"))
		truthy(has("this happened because of you", "because"))
		truthy(has("You will take aggro", "will"))
		falsy(has("Willing", "will"))
		falsy(has("Image", "Mage"))
		-- M19.5: a word of another alphabet, whole and in either case
		truthy(has("Можно применить Рык.", "Рык"))
		truthy(has("маг рядом", "Маг"))
		falsy(has("Магазин", "Маг"))
		falsy(has("Зарыка", "Рык"))
		-- M19.6: Han and hangul, with no space around the name
		truthy(has("你可以使用嘲讽。", "嘲讽"))
		truthy(has("도발을 쓸 수 있습니다.", "도발"))
		falsy(has("你可以使用%s。", "嘲讽"))
		eq(argsOf("%s is at %d %% (%.1f)"), "sdf")
	end)
end)

-- The wording rules of the role signals (SPEC-04 §8.6, M12.3): WR-08 (a hypothesis says probably, a fact never does, the
-- cause not known), WR-09 (the drops name no cause, no ability), WR-10 (never an alert), WR-11 (T8 is a prediction, only
-- D7 and T9 a hypothesis), WR-12 (the report's drop lines are facts).
describe("the words of Vigilwarden's proximity (SPEC-11 §6.6, VW-03, M21.5)", function()
	local KEYS = { "VIGIL_PANEL_TITLE", "VIGIL_STATE_FAR", "VIGIL_STATE_CAREFUL", "VIGIL_STATE_MAY", "VIGIL_ROW_RADIUS",
		"VIGIL_RADIUS_UNKNOWN", "VIGIL_MORE", "VIGIL_EMPTY", "VIGIL_UNREADABLE", "VIGIL_TIP_BAND", "VIGIL_TIP_SOURCE",
		"VIGIL_TIP_BAND_WHY", "VIGIL_TIP_RADIUS", "VIGIL_TIP_FORMULA", "VIGIL_TIP_FORMULA_BOSS", "VIGIL_TIP_MARGIN",
		"VIGIL_TIP_INSIDE", "VIGIL_TIP_STEP_UP", "VIGIL_TIP_STEP_DOWN", "VIGIL_TIP_LIMIT", "VIGIL_WHY_NO_ANSWER",
		"VIGIL_NEAR", "VIGIL_NEAR_SOLO", "VIGIL_NEAR_OFFSET", "VIGIL_NEAR_SOUND", "VIGIL_NEAR_NOTE",
		-- the rest guard, the ghost line and the stealth note (M21.7)
		"VIGIL_GUARD", "VIGIL_TIP_GUARD", "VIGIL_GHOST_MAY", "VIGIL_GHOST_UNKNOWN", "VIGIL_GHOST_NONE", "VIGIL_GHOST_TIP",
		"VIGIL_STEALTH", "VIGIL_NEAR_GHOST", "VIGIL_REST", "VIGIL_REST_NOTE", "VIGIL_REST_INNS", "WHY_OFF_REST",
		-- the click on a row (M21.8)
		"VIGIL_TIP_CLICK", "VIGIL_TIP_NO_CLICK", "VIGIL_CLICK", "VIGIL_CLICK_NOTE" }
	local NEVER = { enUS = { "will", "safe", "clear", "certain" }, itIT = { "sicuro", "sicura", "libero", "certamente" } }

	it("never say will, safe or clear, in either language", function()
		for code, words in pairs(NEVER) do
			local all = strings(code)
			for _, key in ipairs(KEYS) do
				local text = " " .. all[key]:lower() .. " "
				for _, word in ipairs(words) do falsy(text:find("%f[%a]" .. word .. "%f[%A]"), code .. " " .. key) end
			end
		end
	end)

	it("say *may* where they speak of an attack and *estimated* wherever a distance is inferred", function()
		local en, it = strings("enUS"), strings("itIT")
		contains(en.VIGIL_STATE_MAY:lower(), "may")
		contains(en.VIGIL_NEAR_SOUND, "may")
		for _, key in ipairs({ "VIGIL_ROW_RADIUS", "VIGIL_EMPTY", "VIGIL_TIP_RADIUS", "VIGIL_TIP_MARGIN" }) do
			contains(en[key], "estimated", key)
			contains(it[key], "stimat", key)
		end
		contains(en.VIGIL_TIP_LIMIT, "not a guarantee")
	end)

	it("say *may* and *estimated* for a ghost, and *hypothesis* for stealth (M21.7)", function()
		local en, it = strings("enUS"), strings("itIT")
		contains(en.VIGIL_GHOST_MAY:lower(), "may")
		for _, key in ipairs({ "VIGIL_GHOST_MAY", "VIGIL_GHOST_NONE" }) do
			contains(en[key], "estimated", key)
			contains(it[key], "stimat", key)
		end
		contains(en.VIGIL_GHOST_TIP, "not a guarantee")
		contains(en.VIGIL_STEALTH, "hypothesis")
		contains(it.VIGIL_STEALTH, "ipotesi")
	end)

	it("say that a click may pick another enemy of the same name (M21.8, CK-07)", function()
		local en, it = strings("enUS"), strings("itIT")
		for _, key in ipairs({ "VIGIL_TIP_CLICK", "VIGIL_CLICK_NOTE" }) do
			contains(en[key], "may pick another one", key)
			contains(it[key], "può sceglierne un altro", key)
		end
	end)
end)

describe("the words of the hint behind the camera (SPEC-11 §11.2, DR-02-DR-04, M22.3)", function()
	local KEYS = { "VIGIL_BEHIND", "VIGIL_BEHIND_STATE", "VIGIL_TIP_BEHIND", "VIGIL_TIP_BEHIND_UNKNOWN", "VIGIL_DIRECTION",
		"VIGIL_DIRECTION_NOTE", "VIGIL_DIRECTION_OFFSCREEN", "VIGIL_DIRECTION_OFFSCREEN_UNKNOWN", "VIGIL_DIRECTION_Y",
		"WHY_OFF_DIRECTION" }
	local NEVER = {
		enUS = { "behind you", "left", "right", "ahead", "will", "safe", "clear", "certain" },
		itIT = { "dietro di te", "alle tue spalle", "sinistra", "destra", "davanti", "sicuro", "sicura", "libero", "certamente" },
	}

	it("say the camera, never behind you nor a side, and never safe", function()
		for code, words in pairs(NEVER) do
			local all = strings(code)
			for _, key in ipairs(KEYS) do
				local text = " " .. all[key]:lower() .. " "
				for _, word in ipairs(words) do falsy(text:find("%f[%a]" .. word .. "%f[%A]"), code .. " " .. key .. ": " .. word) end
			end
		end
		local en, it = strings("enUS"), strings("itIT")
		contains(en.VIGIL_BEHIND, "camera")
		contains(it.VIGIL_BEHIND, "telecamera")
	end)

	it("say *hypothesis* under the arc, *may* in the tooltip and that no arc is not a guarantee", function()
		local en, it = strings("enUS"), strings("itIT")
		contains(en.VIGIL_BEHIND_STATE, "hypothesis")
		contains(it.VIGIL_BEHIND_STATE, "ipotesi")
		contains(en.VIGIL_TIP_BEHIND, "may")
		contains(en.VIGIL_TIP_BEHIND, "detected")
		contains(en.VIGIL_TIP_BEHIND, "hypothesis")
		contains(it.VIGIL_TIP_BEHIND, "rilevato")
		contains(it.VIGIL_TIP_BEHIND, "ipotesi")
		contains(en.VIGIL_DIRECTION_NOTE, "not a guarantee")
		contains(it.VIGIL_DIRECTION_NOTE, "non è una garanzia")
	end)
end)

describe("the words of the role signals (SPEC-04 §8.6, WR-08-WR-12)", function()
	local HYP = { enUS = { "probably", "likely", "maybe", "perhaps", "possibly", "seems" },
		itIT = { "probabilmente", "forse", "possibilmente", "sembra" } }
	local PROBABLY = { enUS = "probably", itIT = "probabilmente" }
	local NOT_KNOWN = { enUS = "The cause is not known.", itIT = "La causa non è nota." }
	local DROP_WORDS = { "taunt", "resist", "redirect", "misdirect", "used", "cast", "ability", "spell", "aura", "buff",
		"provocazione", "reindirizz", "usat", "lanciat", "abilità", "incantesim" }
	-- plain substring in lower case ASCII (the Italian stems are prefixes)
	local function low(x) return (x:gsub("[A-Z]", string.lower)) end
	local function contain(text, word) return low(text):find(low(word), 1, true) ~= nil end
	local function count(text, word)
		local n, from = 0, 1
		while true do
			local i, j = low(text):find(low(word), from, true)
			if not i then return n end
			n, from = n + 1, j + 1
		end
	end
	local function ends(text, tail) return text:sub(-#tail) == tail end
	local function dropKeys(code)
		local out = {}
		for key in pairs(strings(code)) do
			if key:find("^COACH_.*DROP") or key:find("^COACH_WHY_DROP") or key:find("^REPORT_DROP") then
				out[#out + 1] = key
			end
		end
		table.sort(out)
		return out
	end

	for _, code in ipairs(LANGUAGES) do
		it("WR-08: a hypothesis says probably once and ends with the cause not known; a fact never says probably (" .. code .. ")",
			function()
			local L, R = strings(code), rules()
			for key in pairs(R.SIGNAL_HYPOTHESIS) do
				local text = L[key]
				if key:find("^COACH_WHY") then
					truthy(ends(text, NOT_KNOWN[code]), code .. " " .. key)
				else
					eq(count(text, PROBABLY[code]), 1, code .. " " .. key)
				end
			end
			-- the raw forms and the reason of every raw drop are facts: no word of hypothesis, but the cause not known
			for _, key in ipairs({ "COACH_TANK_DROP_RAW", "COACH_DROP_RAW" }) do
				for _, word in ipairs(HYP[code]) do falsy(contain(L[key], word), code .. " " .. key .. ": " .. word) end
			end
			for _, key in ipairs({ "COACH_WHY_DROP_RAW", "COACH_WHY_DROP_OTHER_RAW" }) do
				truthy(ends(L[key], NOT_KNOWN[code]), code .. " " .. key)
				for _, word in ipairs(HYP[code]) do falsy(contain(L[key], word), code .. " " .. key .. ": " .. word) end
			end
			-- no other text of the Coach or of the alerts is a hypothesis
			for _, key in ipairs(wordingKeys(code)) do
				-- X1 without a readable yes says *perhaps* in the owner's own words (M18.9): the cast is a fact, what it allows not
				if (key:find("^COACH_") or key:find("^ALERT_")) and not R.SIGNAL_HYPOTHESIS[key]
					and key ~= "COACH_TACTIC_MAY_INTERRUPT" then
					for _, word in ipairs(HYP[code]) do falsy(contain(L[key], word), code .. " " .. key .. ": " .. word) end
				end
			end
		end)

		it("WR-09: the texts of a drop say neither a cause nor that anyone used or cast anything (" .. code .. ")", function()
			local keys = dropKeys(code)
			truthy(#keys >= 8, "keys: " .. #keys)
			for _, key in ipairs(keys) do
				local text = strings(code)[key]
				for _, word in ipairs(DROP_WORDS) do falsy(contain(text, word), code .. " " .. key .. ": " .. word) end
				for _, list in ipairs({ CAUSE, ABILITY, BLAME }) do
					for _, word in ipairs(list) do falsy(has(text, word), code .. " " .. key .. ": " .. word) end
				end
				falsy(has(text, "rank") or has(text, "ranks"), code .. " " .. key .. ": lower ranks stays where it was")
			end
		end)

		it("WR-10: no alert text is a hypothesis and M12 adds no ALERT_ key (" .. code .. ")", function()
			local L = strings(code)
			for key, text in pairs(L) do
				if key:find("^ALERT_") then
					for _, word in ipairs(HYP[code]) do falsy(contain(text, word), code .. " " .. key .. ": " .. word) end
				end
			end
			for _, list in ipairs({ rules().SIGNAL_MESSAGES, rules().SIGNAL_REASONS }) do
				for _, key in ipairs(list) do falsy(key:find("^ALERT_"), key) end
			end
		end)

		it("WR-11: T8 says may and about, in the words of a prediction about another mob (" .. code .. ")", function()
			local L, R = strings(code), rules()
			local may = code == "enUS" and { "may" } or { "potresti", "potrebbe" }
			local about = code == "enUS" and "about %d s" or "circa %d s"
			contains(L.COACH_TANK_OVERTAKE_MOB, about)
			local found = false
			for _, word in ipairs(may) do found = found or has(L.COACH_TANK_OVERTAKE_MOB, word) end
			truthy(found, code .. " COACH_TANK_OVERTAKE_MOB")
			for _, word in ipairs(CERTAIN) do
				falsy(has(L.COACH_TANK_OVERTAKE_MOB, word), code .. ": " .. word)
				falsy(has(L.COACH_WHY_TREND_MOB, word), code .. ": " .. word)
			end
			eq(R.SIGNAL_PREDICTED.COACH_TANK_OVERTAKE_MOB, true)
			-- a prediction names the confidence word of its trend
			eq(argsOf(L.COACH_WHY_TREND_MOB), "fs")
			-- the other signals make no prediction: no "about N s" in a drop or in the spread
			for _, key in ipairs({ "COACH_TANK_DROP", "COACH_DROP", "COACH_SPREAD", "COACH_WHY_SPREAD" }) do
				falsy(contain(L[key], code == "enUS" and "about" or "circa"), code .. " " .. key)
			end
		end)

		it("WR-12: the report's drop lines, when there are some, are facts without a word of hypothesis (" .. code .. ")",
			function()
			for key, text in pairs(strings(code)) do
				if key:find("^REPORT_DROP") then
					for _, word in ipairs(HYP[code]) do falsy(contain(text, word), code .. " " .. key .. ": " .. word) end
				end
			end
			truthy(true)
		end)
	end

	it("has every key of the role signals in both languages with the arguments CoachRules formats", function()
		local R = rules()
		for _, code in ipairs(LANGUAGES) do
			for _, list in ipairs({ R.SIGNAL_MESSAGES, R.SIGNAL_REASONS }) do
				for _, key in ipairs(list) do
					notNil(strings(code)[key], code .. " " .. key)
					notNil(R.KEYS[key], key)
					eq(argsOf(strings(code)[key]), (R.KEYS[key]:gsub("c", "s")), code .. " " .. key)
				end
			end
		end
	end)

	it("finds the words it looks for (the checks themselves)", function()
		eq(count("probably probably", "probably"), 2)
		truthy(contain("It was USED", "used"))
		falsy(contain("The cause is unknown", "cast"))
	end)
end)

-- The time to pull per mob (SPEC-07 §8, TP-01; M11.3): its keys follow the same rules. FOCUS_PULL_TREND gives the
-- length of the window of past readings ("in 5 s"), not a prediction.
describe("the words of the time to pull (SPEC-07 §8, TP-01)", function()
	local function pullKeys(code)
		local out = {}
		for key in pairs(strings(code)) do
			if key:find("^FOCUS_PULL_") or key:find("^FOCUS_NET") or key:find("^FOCUS_BAR_PULL_") then out[#out + 1] = key end
		end
		table.sort(out)
		return out
	end
	local MAY = { FOCUS_PULL_MAY = true, FOCUS_PULL_MAY_YOU = true, FOCUS_BAR_PULL_IN = true }
	local TIMED = { FOCUS_PULL_MAY = true, FOCUS_PULL_MAY_YOU = true, FOCUS_BAR_PULL_IN = true,
		FOCUS_PULL_TIME = true, FOCUS_BAR_PULL_NEAREST = true }

	for _, code in ipairs(LANGUAGES) do
		it("says may and about, never will, names no cause, ability or blame (" .. code .. ")", function()
			local keys = pullKeys(code)
			truthy(#keys >= 20, "keys: " .. #keys)
			local may = code == "enUS" and { "may" } or { "potresti", "potrebbe" }
			local about = code == "enUS" and "about %d s" or "circa %d s"
			for _, key in ipairs(keys) do
				local text = strings(code)[key]
				for _, list in ipairs({ CAUSE, ABILITY, BLAME, CERTAIN }) do
					for _, word in ipairs(list) do falsy(has(text, word), code .. " " .. key .. ": " .. word) end
				end
				if TIMED[key] then
					contains(text, about, code .. " " .. key)
				elseif key ~= "FOCUS_PULL_TREND" then
					falsy(text:find("%d s", 1, true), code .. " " .. key .. " has seconds: add it to TIMED")
				end
				if MAY[key] then
					local found = false
					for _, word in ipairs(may) do found = found or has(text, word) end
					truthy(found, code .. " " .. key)
				end
			end
			-- a time that is not a sentence says it is predicted
			local predicted = code == "enUS" and "predicted" or "previsto"
			contains(strings(code).FOCUS_PULL_TIME, predicted)
			contains(strings(code).FOCUS_BAR_PULL_NEAREST, predicted)
		end)
	end
end)

---------------------------------------------------------------------------------------------------------------------
-- The words of the threat tool (M16.4, SPEC-04 §9.6, WR-13-WR-15)
---------------------------------------------------------------------------------------------------------------------
describe("the words of the threat tool (SPEC-04 §9.6)", function()
	local SENTENCES = { "COACH_TOOL_DROP", "COACH_TOOL_LOWER", "COACH_TOOL_TAUNT", "COACH_TOOL_PROTECT",
		"COACH_TOOL_CONTROL", "COACH_TOOL_INTERRUPT", "COACH_TOOL_SILENCE", "COACH_TOOL_WEAKEN", "COACH_TOOL_STRIP" }

	local function toolKeys(code)
		local out = {}
		for key in pairs(strings(code)) do
			if key:find("^COACH_TOOL_") or key == "DEMO_TOOL" then out[#out + 1] = key end
		end
		table.sort(out)
		return out
	end

	for _, code in ipairs(LANGUAGES) do
		it("names no ability or class of its own, no cause, no blame (WR-13, " .. code .. ")", function()
			local keys = toolKeys(code)
			eq(#keys, 28, "keys: " .. #keys)   -- 14 of M16.4, and M17.4: five sentences, five kinds, four forms
			for _, key in ipairs(keys) do
				for _, list in ipairs({ CAUSE, ABILITY, BLAME, CERTAIN }) do
					for _, word in ipairs(list) do falsy(has(strings(code)[key], word), code .. " " .. key .. ": " .. word) end
				end
			end
		end)

		it("says you can, never that it will (WR-14, " .. code .. ")", function()
			local can = code == "enUS" and { "you can", "it can" } or { "puoi", "può" }
			local never = code == "enUS" and { "will", "would", "guaranteed", "used", "dropped", "lowered" }
				or { "funzionerà", "sicuramente", "usata", "ridotta", "azzerata", "ti toglie" }
			for _, key in ipairs(SENTENCES) do
				local text = strings(code)[key]
				local found = false
				for _, word in ipairs(can) do found = found or text:lower():find(word, 1, true) ~= nil end
				truthy(found, code .. " " .. key)
				truthy(text:sub(1, 8) == (code == "enUS" and "You can " or "Puoi usa"), code .. " " .. key .. " offers")
			end
			for _, key in ipairs(toolKeys(code)) do
				for _, word in ipairs(never) do falsy(has(strings(code)[key], word), code .. " " .. key .. ": " .. word) end
			end
		end)

		it("formats every key with the arguments of CoachRules.KEYS (" .. code .. ")", function()
			for _, key in ipairs(toolKeys(code)) do
				if key ~= "DEMO_TOOL" then eq(argsOf(strings(code)[key]), rules().KEYS[key], code .. " " .. key) end
			end
		end)

		it("keeps the tools out of the alerts (WR-15, " .. code .. ")", function()
			-- whole words from their start ("affidabilità" is no "abilità"); ASCII letters only are lowered, since
			-- string.lower changes the bytes of accented letters on some systems and not on others
			local words = code == "enUS" and { "you can use", "ability" } or { "puoi usare", "abilità" }
			local function offers(text)
				local low = " " .. text:gsub("[A-Z]", string.lower)
				for _, word in ipairs(words) do
					if low:find(" " .. word, 1, true) then return word end
				end
				return nil
			end
			notNil(offers(code == "enUS" and "You can use it" or "La tua abilità"), "the check itself")
			for key, text in pairs(strings(code)) do
				if key:find("^ALERT_") then
					falsy(key:find("TOOL"), key)
					isNil(offers(text), code .. " " .. key)
				end
			end
		end)
	end

	it("gives every kind of the table its sentence and its name, and every rule only kinds of the table", function()
		local R, kinds = rules(), {}
		for _, list in ipairs({ Mock.ns.Abilities.KINDS, Mock.ns.Abilities.TACTIC_KINDS }) do
			for _, kind in ipairs(list) do
				kinds[kind] = true
				notNil(strings("enUS")[R.TOOL_SENTENCES[kind]], kind)
				notNil(strings("enUS")[R.TOOL_KINDS[kind]], kind)
			end
		end
		for _, form in ipairs(Mock.ns.Abilities.FORMS) do notNil(strings("enUS")[R.TOOL_FORMS[form]], form) end
		local with = {}
		for id, rule in pairs(R.BY_ID) do
			if rule.tools then
				with[#with + 1] = id .. " " .. table.concat(rule.tools, "+") .. (rule.area and " area" or "")
				for _, kind in ipairs(rule.tools) do truthy(kinds[kind], id .. " " .. kind) end
			end
		end
		table.sort(with)
		-- SPEC-04 §9.2, row by row
		deepEq(with, { "D1 drop+lower+control", "D2 lower", "D4 lower", "D6 lower", "T1 taunt area", "T2 taunt", "T3 protect",
			"T5 protect", "X1 interrupt+silence+control", "X2 control", "X3 weaken", "X4 strip",   -- + SPEC-04 §10.5
			"Y1 control" })   -- + SPEC-04 §11.2: the control tool of Y1, forms stun, root and slow
		for id, rule in pairs(R.BY_ID) do
			if rule.tools and not rule.tactic then
				local tank = id:sub(1, 1) == "T"
				for _, kind in ipairs(rule.tools) do
					if not Mock.ns.Abilities.IsTactic(kind) then
						eq(kind == "taunt" or kind == "protect", tank, "CA-06: " .. id .. " " .. kind)
					end
				end
			end
		end
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The words of the tactical advice (M17.4, SPEC-04 §10.6, WR-16-WR-18)
---------------------------------------------------------------------------------------------------------------------
describe("the words of the tactical advice (SPEC-04 §10.6)", function()
	-- every key M17.4 adds: the messages, the reasons, the notes, the short forms, the tool sentences, kinds and forms
	local function tacticKeys()
		local R, keys = rules(), {}
		for _, list in ipairs({ R.TACTIC_MESSAGES, R.TACTIC_REASONS, R.TACTIC_NOTES }) do
			for _, key in ipairs(list) do keys[#keys + 1] = key end
		end
		for _, short in pairs(R.TACTIC_SHORT) do keys[#keys + 1] = short end
		for _, kind in ipairs(Mock.ns.Abilities.TACTIC_KINDS) do
			keys[#keys + 1] = R.TOOL_SENTENCES[kind]
			keys[#keys + 1] = R.TOOL_KINDS[kind]
		end
		for _, form in ipairs(Mock.ns.Abilities.FORMS) do keys[#keys + 1] = R.TOOL_FORMS[form] end
		return keys
	end

	-- WR-17: no position and no distance; WR-18: no immunity, no promise.
	local POSITION = { "yards", "yard", "metres", "meters", "behind", "in front", "left", "right", "north", "south",
		"away from", "metri", "dietro", "davanti", "sinistra", "destra", "lontano da" }
	local PROMISE = { "immune", "immuni", "immune to", "is interrupted", "gets interrupted", "stops", "resists",
		"funzionerà", "sarà interrotto", "verrà interrotto", "è immune", "reggerà", "will" }

	for _, code in ipairs(LANGUAGES) do
		it("WR-16: names no ability, class, mob or creature type, no cause, no blame (" .. code .. ")", function()
			local creatures = code == "enUS" and { "beast", "demon", "undead", "humanoid", "dragonkin", "elemental" }
				or { "bestia", "demone", "non morto", "umanoide", "elementale", "drago" }
			for _, key in ipairs(tacticKeys()) do
				local text = strings(code)[key]
				notNil(text, code .. " " .. key)
				for _, list in ipairs({ CAUSE, ABILITY, BLAME, creatures }) do
					for _, word in ipairs(list) do falsy(has(text, word), code .. " " .. key .. ": " .. word) end
				end
			end
		end)

		it("WR-17: says no position, no distance and no direction but towards the tank (" .. code .. ")", function()
			for _, key in ipairs(tacticKeys()) do
				for _, word in ipairs(POSITION) do falsy(has(strings(code)[key], word), code .. " " .. key .. ": " .. word) end
			end
			local direction = code == "enUS" and "towards the tank" or "al tank"
			truthy(has(strings(code).COACH_TACTIC_TO_TANK, direction), "the one direction allowed")
			for _, key in ipairs(tacticKeys()) do
				if key ~= "COACH_TACTIC_TO_TANK" then
					falsy(has(strings(code)[key], "towards"), code .. " " .. key)
				end
			end
		end)

		it("WR-18: says a mob is or is not immune, that a cast will be interrupted or a control hold: never (" .. code .. ")", function()
			for _, key in ipairs(tacticKeys()) do
				local text = strings(code)[key]
				for _, word in ipairs(PROMISE) do
					if not (key == "COACH_TACTIC_IMMUNE_UNKNOWN" and (word == "will")) then
						falsy(has(text, word), code .. " " .. key .. ": " .. word)
					end
				end
			end
			-- the note on immunity is always a "not known" (TA-04)
			local note = strings(code).COACH_TACTIC_IMMUNE_UNKNOWN
			local unknown = code == "enUS" and "not known" or "non si sa"
			truthy(note:lower():find(unknown, 1, true), note)
		end)

		it("offers: every message and tool sentence says you can (TA-04, " .. code .. ")", function()
			local can = code == "enUS" and { "you can", "you may be able to" } or { "puoi" }
			for _, key in ipairs(rules().TACTIC_MESSAGES) do
				if key ~= "COACH_TACTIC_STRIP" or true then
					local text, found = strings(code)[key]:lower(), false
					for _, word in ipairs(can) do found = found or text:find(word, 1, true) ~= nil end
					truthy(found, code .. " " .. key)
				end
			end
		end)

		it("keeps the short forms of X1-X4 to three words, no number and no name (" .. code .. ")", function()
			for message, short in pairs(rules().TACTIC_SHORT) do
				local text = strings(code)[short]
				local words = 0
				for _ in text:gmatch("%S+") do words = words + 1 end
				truthy(words <= 3, code .. " " .. short)
				falsy(text:find("%d"), short)
				falsy(text:find("%%"), short)
				eq(rules().SHORT[message], short)
			end
			eq(strings("enUS").COACH_SHORT_INTERRUPT, "Interrupt")
			eq(strings("itIT").COACH_SHORT_INTERRUPT, "Interrompi")
			eq(strings("enUS").COACH_SHORT_MAY_INTERRUPT, "Interrupt?")
			eq(strings("itIT").COACH_SHORT_MAY_INTERRUPT, "Interrompi?")
		end)

		it("formats every tactical key with the arguments of CoachRules.KEYS (" .. code .. ")", function()
			for _, key in ipairs(tacticKeys()) do eq(argsOf(strings(code)[key]), rules().KEYS[key], code .. " " .. key) end
		end)

		it("keeps the tactical words out of the alerts (WR-15, M17.4, " .. code .. ")", function()
			for key in pairs(strings(code)) do
				if key:find("^ALERT_") then falsy(key:find("TACTIC") or key:find("INTERRUPT"), key) end
			end
		end)
	end

	it("says it otherwise in every language when nobody knows whether the cast can be interrupted (M18.9)", function()
		local seen = 0
		for _, code in ipairs(Mock.ns.Config.LANGUAGES) do
			local L = code ~= "auto" and strings(code) or {}
			if L.COACH_TACTIC_INTERRUPT then
				seen = seen + 1
				notNil(L.COACH_TACTIC_MAY_INTERRUPT, code); notNil(L.COACH_SHORT_MAY_INTERRUPT, code)
				ne(L.COACH_TACTIC_MAY_INTERRUPT, L.COACH_TACTIC_INTERRUPT, code)
				ne(L.COACH_SHORT_MAY_INTERRUPT, L.COACH_SHORT_INTERRUPT, code)
				local last = L.COACH_SHORT_MAY_INTERRUPT
				truthy(last:find("%?$") or last:find("？$") or last:find(";$"), code .. " asks: " .. last)
			end
		end
		truthy(seen >= 23, "languages: " .. seen)   -- 25, but for the two partial files of Tests/new_locale.py
		eq(strings("enUS").COACH_TACTIC_MAY_INTERRUPT, "A mob is casting: you may be able to interrupt it")
		eq(strings("itIT").COACH_TACTIC_MAY_INTERRUPT, "Un mob sta lanciando: forse puoi interromperlo")
	end)

	it("keeps every tactical message within 60 characters in English", function()
		for _, key in ipairs(rules().TACTIC_MESSAGES) do
			local text = strings("enUS")[key]:format("Longestname")
			truthy(#text <= 60, key .. " " .. #text)
		end
	end)

	it("gives every X rule its message, reason and short form, and a base that is no prediction", function()
		for _, id in ipairs(rules().TACTIC_IDS) do
			local rule = rules().BY_ID[id]
			truthy(rule.tactic and rule.needsTool and rule.tools, id)
			eq(rule.base, "detected", id)
			truthy(rule.signal == nil, id)
		end
		eq(rules().X1.priority, 75)
		eq(rules().X2.priority, 74)
		eq(rules().X4.priority, 25)
		eq(rules().X3.priority, 15)
		eq(rules().X1.cooldown, 0)
		eq(rules().X2.cooldown, 8)
		eq(rules().X3.cooldown, 30)
		eq(rules().X4.cooldown, 8)
	end)
end)

---------------------------------------------------------------------------------------------------------------------
-- The words of the signs (M20.2, SPEC-04 §11.5, WR-19-WR-21), in every language the addon ships
---------------------------------------------------------------------------------------------------------------------
describe("the words of the signs (SPEC-04 §11.5, WR-19-WR-21)", function()
	-- The word each file already uses for *may* (the verb of COACH_TANK_OVERTAKE), also with its capital: a plain
	-- substring (huHU and trTR write it as an ending, jaJP, koKR and zh as a phrase).
	local MAY = {
		enUS = { "may", "May" }, itIT = { "potrebbe", "Potrebbe" }, csCZ = { "může", "Může", "mohl" }, daDK = { "kan", "Kan" },
		deDE = { "könnte", "Könnte", "kann", "Kann" }, elGR = { "μπορεί", "Μπορεί" }, esES = { "puede", "Puede" },
		fiFI = { "voi", "Voi" }, frFR = { "peut", "Peut" }, huHU = { "hat", "het" }, idID = { "bisa", "Bisa" },
		jaJP = { "可能性" }, koKR = { "수 있" }, nbNO = { "kan", "Kan" }, nlNL = { "kan", "Kan" },
		plPL = { "może", "Może", "mógł" }, ptBR = { "pode", "Pode" }, roRO = { "poate", "Poate" },
		ruRU = { "может", "Может", "мог" }, svSE = { "kan", "Kan" }, trTR = { "abilir", "olabilir" },
		ukUA = { "може", "Може", "міг" }, viVN = { "có thể", "Có thể" }, zhCN = { "可能" }, zhTW = { "可能" },
	}
	local PROBABLY = { enUS = { "probably", "likely", "maybe", "perhaps", "possibly", "seems" },
		itIT = { "probabilmente", "forse", "possibilmente", "sembra" } }
	local NOT_SEEN = { enUS = { "not known", "cannot be seen" }, itIT = { "non si sa", "non si vede" } }
	local HUMANOID = { enUS = "humanoid", itIT = "umanoide" }
	-- Every language that has these keys: a partial file of the test of a new language (Tests/new_locale.py) has not.
	local partial = 0
	local function languages()
		local out = {}
		partial = 0
		for _, code in ipairs(Mock.ns.Config.LANGUAGES) do
			if code ~= "auto" then
				if strings(code).COACH_MAY_FLEE ~= nil then out[#out + 1] = code else partial = partial + 1 end
			end
		end
		return out
	end
	local function says(text, list)
		for _, word in ipairs(list) do
			if text:find(word, 1, true) then return true end
		end
		return false
	end
	local function lowerAscii(x) return (x:gsub("[A-Z]", string.lower)) end

	it("is written in every language: 25 of them, with the verb for may known to this test", function()
		local seen = 0
		for _, code in ipairs(languages()) do
			seen = seen + 1
			notNil(MAY[code], code)
		end
		eq(seen + partial, 25)
	end)

	it("WR-19: Y1 and Y2 say it may be, in their message and in the short form of Y1, in every language", function()
		local R = rules()
		for _, code in ipairs(languages()) do
			local L = strings(code)
			for _, key in ipairs({ "COACH_MAY_FLEE", "COACH_SHORT_FLEE", "COACH_PET_PULLED" }) do
				truthy(says(L[key], MAY[code]), code .. " " .. key .. ": " .. L[key])
				truthy(R.SIGN_HYPOTHESIS[key], key)
			end
			-- a certainty or a probability is not what Y1 and Y2 have (WR-19): not *will*, *probably*, *always*
			for _, key in ipairs({ "COACH_MAY_FLEE", "COACH_SHORT_FLEE", "COACH_PET_PULLED", "COACH_WHY_FLEE",
				"COACH_WHY_PET_PULLED" }) do
				for _, word in ipairs(CERTAIN) do falsy(has(L[key], word), code .. " " .. key .. ": " .. word) end
				for _, word in ipairs(PROBABLY[code] or {}) do
					falsy(lowerAscii(L[key]):find(word, 1, true), code .. " " .. key .. ": " .. word)
				end
				falsy(has(L[key], "always") or has(L[key], "sempre"), code .. " " .. key)
			end
		end
		local keys = {}
		for key in pairs(R.SIGN_HYPOTHESIS) do keys[#keys + 1] = key end
		table.sort(keys)
		deepEq(keys, { "COACH_MAY_FLEE", "COACH_PET_PULLED", "COACH_SHORT_FLEE", "COACH_WHY_FLEE", "COACH_WHY_PET_PULLED" })
		-- the exception to WR-02 and WR-08 is for these keys alone: none of them is a role signal, and no drop key is one
		for key in pairs(R.SIGN_HYPOTHESIS) do falsy(R.SIGNAL_HYPOTHESIS[key], key) end
	end)

	it("WR-19: a short form says may only where it predicts or where it is a hypothesis of a sign (enUS, itIT)", function()
		local R = rules()
		for _, code in ipairs({ "enUS", "itIT" }) do
			local L = strings(code)
			for message, key in pairs(R.SHORT) do
				if key and says(L[key], MAY[code]) then
					truthy(R.PREDICTED[message] or R.SIGNAL_PREDICTED[message] or R.SIGN_HYPOTHESIS[message],
						code .. " " .. message .. " says may: " .. L[key])
				end
			end
		end
	end)

	it("WR-20: the reasons of Y1 and Y2 say what is not known or not seen, never a cause or a blame (enUS, itIT)", function()
		for _, code in ipairs({ "enUS", "itIT" }) do
			local L = strings(code)
			truthy(says(lowerAscii(L.COACH_WHY_FLEE), NOT_SEEN[code]), code .. " COACH_WHY_FLEE")
			truthy(says(lowerAscii(L.COACH_WHY_PET_PULLED), NOT_SEEN[code]), code .. " COACH_WHY_PET_PULLED")
			for _, key in ipairs(rules().SIGN_REASONS) do
				for _, list in ipairs({ CAUSE, BLAME }) do
					for _, word in ipairs(list) do falsy(has(L[key], word), code .. " " .. key .. ": " .. word) end
				end
			end
		end
		for _, code in ipairs(languages()) do
			for _, key in ipairs(rules().SIGN_REASONS) do
				for _, word in ipairs(CAUSE) do falsy(has(strings(code)[key], word), code .. " " .. key .. ": " .. word) end
			end
		end
	end)

	it("WR-21: Y3 is a fact: it says nothing of may in any language, and *humanoid* is only in the reason of Y1", function()
		local R = rules()
		for _, code in ipairs(languages()) do
			local L = strings(code)
			for _, key in ipairs({ "COACH_ON_PET", "COACH_SHORT_PET", "COACH_WHY_PET_HOLDS", "COACH_WHY_PET_TARGET" }) do
				falsy(says(L[key], MAY[code]), code .. " " .. key .. ": " .. L[key])
				falsy(R.SIGN_HYPOTHESIS[key], key)
				for _, word in ipairs(PROBABLY[code] or {}) do
					falsy(lowerAscii(L[key]):find(word, 1, true), code .. " " .. key .. ": " .. word)
				end
			end
		end
		for _, code in ipairs({ "enUS", "itIT" }) do
			local L = strings(code)
			for key, text in pairs(L) do
				if key:find("^COACH_") and key ~= "COACH_WHY_FLEE" then
					falsy(has(text, HUMANOID[code]), code .. " " .. key .. ": a creature type")
				end
			end
			truthy(has(L.COACH_WHY_FLEE, HUMANOID[code]), code)
		end
	end)

	it("says no number, no name and no ability, within 60 characters and three words for the short forms (WR-06)", function()
		local R = rules()
		for _, code in ipairs(languages()) do
			local L = strings(code)
			for _, key in ipairs({ unpack(R.SIGN_MESSAGES) }) do
				eq(argsOf(L[key]), "", code .. " " .. key)
				falsy(L[key]:find("[0-9]"), code .. " " .. key)
			end
			for _, key in ipairs(R.SIGN_REASONS) do
				eq(argsOf(L[key]), "", code .. " " .. key)
				falsy(L[key]:find("[0-9]"), code .. " " .. key)
			end
			for _, key in ipairs({ "COACH_SHORT_FLEE", "COACH_SHORT_PET" }) do
				local n = 0
				for _ in L[key]:gmatch("%S+") do n = n + 1 end
				truthy(n <= 3, code .. " " .. key .. ": " .. L[key])
				falsy(L[key]:find("[0-9]"), code .. " " .. key)
			end
		end
		for _, key in ipairs(R.SIGN_MESSAGES) do
			truthy(#strings("enUS")[key] <= 60, key)
		end
		for _, key in ipairs({ "COACH_MAY_FLEE", "COACH_PET_PULLED", "COACH_ON_PET", "COACH_WHY_FLEE", "COACH_WHY_PET_PULLED",
			"COACH_WHY_PET_HOLDS", "COACH_WHY_PET_TARGET", "COACH_SHORT_FLEE", "COACH_SHORT_PET" }) do
			eq(R.KEYS[key], "", key)
		end
	end)

	it("keeps the signs out of the alerts: no ALERT_ key, no sound (YC-03)", function()
		for _, list in ipairs({ rules().SIGN_MESSAGES, rules().SIGN_REASONS }) do
			for _, key in ipairs(list) do falsy(key:find("^ALERT_"), key) end
		end
		for key in pairs(strings("enUS")) do
			if key:find("^ALERT_") then
				falsy(key:find("FLEE") or key:find("PET_PULLED") or key:find("ON_PET"), key)
			end
		end
	end)

	it("gives every sign its rule: a `sign` switch instead of a tactic or a signal, no cooldown, the priorities of §11.4",
		function()
		local R = rules()
		local want = { Y1 = { 18, "coachflee", "hypothesis" }, Y2 = { 17, "coachpet", "hypothesis" },
			Y3 = { 50, "coachpet", "detected" } }
		for id, expected in pairs(want) do
			local rule = R.BY_ID[id]
			eq(rule.priority, expected[1], id)
			eq(rule.sign, expected[2], id)
			eq(rule.base, expected[3], id)
			eq(rule.cooldown, 0, id)
			isNil(rule.tactic, id)
			isNil(rule.signal, id)
		end
		deepEq(R.SIGN_IDS, { "Y1", "Y2", "Y3" })
		eq(R.SHORT.COACH_MAY_FLEE, "COACH_SHORT_FLEE")
		eq(R.SHORT.COACH_ON_PET, "COACH_SHORT_PET")
		eq(R.SHORT.COACH_PET_PULLED, false, "Y2 does not say which mob")
	end)
end)
