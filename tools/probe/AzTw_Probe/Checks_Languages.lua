-- AzTw Probe, check P18 (step M19.3): the languages and fonts of the client, for the interface translations of M19.
-- Development only, never distributed.
-- Spec: docs/specs/SPEC-08-quality-probe-release.md, section 1 (rules PRB-01 to PRB-06, P18) and section 11 (the
-- languages of the interface, the fonts per script); ADR 0029. Every API used here was checked against the Forever
-- dump (build 70170) on 2026-12-09: GetLocale, GetAvailableLocales (ignoreLocaleRestrictions, default false) and
-- GetOSLocale (system Locale, cstring); C_Intl.GetCurrentLocale (cstring); CreateFontFamily (name, members:
-- CreateFontFamilyMemberInfo {alphabet: FontAlphabet, file, height, flags}; SimpleFont); GetFonts (table of cstring);
-- the Font method GetFontObjectForAlphabet (alphabet; SimpleFont) and GetFont (fontFile, height, flags); the
-- FontString methods SetFont (fontFile, fontHeight, flags nilable; success bool), SetFontObject, SetText,
-- GetStringWidth, GetNumLines, SetWidth, SetWordWrap, SetJustifyH; CreateFrame. Not in the dump, looked up at run
-- time (PRB-05): the values of Enum.FontAlphabet, the interface globals STANDARD_TEXT_FONT, UNIT_NAME_FONT,
-- DAMAGE_TEXT_FONT, NAMEPLATE_FONT and GameFontNormal, and which font files a client has.
--
--   P18  Read only, in five parts (SPEC-08 P18). `/atwp run P18` reads, now, on this client:
--        locale   GetLocale(); GetAvailableLocales(false) and (true); GetOSLocale() and C_Intl.GetCurrentLocale()
--                 only as their form (letters as l/U, digits as 9) and their language-region code.
--        fonts    the file names (never the folder) of the four interface font globals; the names and values of
--                 Enum.FontAlphabet; for a fixed list of the game's font files and of the addon's own fonts (in the
--                 Azeroth Threatwarden folder, installed next to the probe) whether SetFont on a hidden font string
--                 of the probe answers true; for each alphabet the file GameFontNormal uses (GetFontObjectForAlphabet);
--                 how many font objects GetFonts lists.
--        family   one font family of the probe (CreateFontFamily: Outfit for the Latin alphabet, the addon's Noto Sans
--                 for the Cyrillic one) and a mixed line: its GetStringWidth against the sum of its two parts, each
--                 measured in its own font (SPEC-09 Q119).
--        samples  a fixed test text per script (Greek, Cyrillic, Vietnamese, Romanian, Japanese, simplified and
--                 traditional Chinese, Korean, Thai, Hebrew, Arabic, Hindi, and the game's font with a mixed line),
--                 each in the font SPEC-08 section 11 gives it: whether the font loaded and the width; Thai and
--                 Japanese also in a narrow box (the number of lines). `/atwp show P18` opens the samples window; the
--                 owner looks at each line and writes `/atwp note P18 <row> ok|boxes|reversed|apart|wrap`.
--        format   whether string.format("%2$s %1$s", "a", "b") answers "b a" (positional placeholders, Q121).
--        Each client language keeps its own record (run P18 on a client in another language too).
--
-- The probe never changes a setting, a CVar or a font object of the game (tools/check_probe.py fails if this file
-- names a function that writes one, or calls Set... on a game font object); SetFont is called only on the probe's own
-- font strings, and CreateFontFamily makes one font object of the probe's own. It never reads a name of a player, a
-- mob, a guild or a realm, and sends nothing (the check fails on those names too). The texts are fixed test texts,
-- never game data. Secret values (PRB-02): every answer goes through Probe.Describe or IsSecret first. Everything saved
-- is bounded: fixed keys, capped tables.

local _, Probe = ...

local IsSecret, Describe, Call, API = Probe.IsSecret, Probe.Describe, Probe.Call, Probe.API
local out = Probe.Print
local H = Probe.helpers
local store, stamp, sortedKeys, countsText, sub = H.store, H.stamp, H.sortedKeys, H.countsText, H.sub

local SIZE = 14             -- the height of every test string
local NARROW = 90           -- the width of the narrow boxes (the narrow places of the interface are 60-120)
local MAX_CLIENTS = 6       -- client languages kept
local MAX_CODES = 16        -- locale codes kept per answer
local NAME_MAX = 40         -- characters kept of a file or enum name
local ADDON_FONTS = "Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\"
local GAME_FONTS = "Fonts\\"
local FAMILY_NAME = "AzTw_ProbeMixedFamily"

-- The game's font files of SPEC-08 P18, then the two spellings Core/Compat.lua (GAME_FONT_FILES) uses that differ.
local GAME_FILES = { "FRIZQT__.TTF", "FRIZQT___CYR.TTF", "ARIALN.TTF", "MORPHEUS.TTF", "SKURRI.TTF", "2002.TTF",
    "2002B.TTF", "K_Pagetext.TTF", "K_Damage.TTF", "ARKai_T.ttf", "ARKai_C.ttf", "ARHei.ttf", "bLEI00D.ttf",
    "bHEI01B.ttf", "bKAI00M.ttf", "blei00d.TTF", "bHEI01B.TTF" }
-- The addon's own fonts (Media/Fonts, M19.2): they load only when Azeroth Threatwarden is installed.
local ADDON_FILES = { "Outfit-Regular.ttf", "Outfit-Medium.ttf", "Outfit-SemiBold.ttf", "Orbitron-Bold.ttf",
    "JetBrainsMono-Regular.ttf", "JetBrainsMono-Medium.ttf", "NotoSans-Regular.ttf", "NotoSans-Medium.ttf",
    "NotoSans-SemiBold.ttf", "NotoSansJP-Regular.ttf", "NotoSansJP-SemiBold.ttf" }
local GLOBAL_FONTS = { "STANDARD_TEXT_FONT", "UNIT_NAME_FONT", "DAMAGE_TEXT_FONT", "NAMEPLATE_FONT" }
-- The alphabet of a client's own fonts (as Core/Compat.lua CLIENT_ALPHABET): its STANDARD_TEXT_FONT draws it.
local CLIENT_ALPHABET = { ruRU = "russian", koKR = "korean", zhCN = "simplifiedchinese", zhTW = "traditionalchinese" }

local ZWSP = "\226\128\139" -- U+200B ZERO WIDTH SPACE: where a Thai line may break (Thai has no spaces between words)
local THAI = table.concat({ "ภัย", "คุกคาม:", "รถถัง", "ที่นี่", "ยึด", "ศัตรู", "ไว้" }, ZWSP)
local MIXED_LATIN, MIXED_CYRILLIC = "Threat:", "Угроза"

-- The rows of the samples window, in the order of SPEC-08 P18. font: "addon" (a file of Media/Fonts), "game" (the
-- game's font of `alphabet`: STANDARD_TEXT_FONT on a client of that alphabet, else `file` in Fonts\), "standard" (the
-- client's STANDARD_TEXT_FONT: SPEC-08 section 11 gives Thai, Hebrew, Arabic and Hindi no font). The Japanese text is
-- kana only: the addon's Noto Sans JP is cut to kana, ASCII and the characters of Locales/jaJP.lua (none before M19.6).
-- shipped: a language section 11 ships (its notes decide the verdict); excluded ones only reopen Q118 when `ok`.
local SAMPLES = {
    { key = "greek", font = "addon", file = "NotoSans-Regular.ttf", shipped = "addon",
      text = "Απειλή: ο tank κρατά τον εχθρό. ΑΒΓΔ αβγδ ά έ ή ί ό ύ ώ ϊ ΐ ς" },
    { key = "cyrillic", font = "addon", file = "NotoSans-Regular.ttf", shipped = "addon",
      text = "Угроза: танк держит врага. Ёё Ґґ Єє Іі Її п’ять" },
    { key = "vietnamese", font = "addon", file = "NotoSans-Regular.ttf", shipped = "addon",
      text = "Mối đe dọa: xe tăng giữ kẻ thù. Ắ ằ ẳ ẵ ặ Ơ ơ Ư ư Đ đ ộ ữ" },
    { key = "romanian", font = "addon", file = "NotoSans-Regular.ttf", shipped = "addon",
      text = "Amenințare: tancul ține inamicul. Ș ș Ț ț Ă ă Â â Î î" },
    { key = "japanese", font = "addon", file = "NotoSansJP-Regular.ttf", shipped = "addon",
      text = "ヘイト: タンクが てきを ひきつける", narrow = "ヘイトヘイトタンクがてきをひきつけるヘイト" },
    { key = "hans", font = "game", alphabet = "simplifiedchinese", file = "ARKai_T.ttf", shipped = "game",
      text = "仇恨：坦克稳住敌人。" },
    { key = "hant", font = "game", alphabet = "traditionalchinese", file = "blei00d.TTF", shipped = "game",
      text = "仇恨：坦克穩住敵人。" },
    { key = "korean", font = "game", alphabet = "korean", file = "2002.TTF", shipped = "game",
      text = "위협: 탱커가 적을 붙잡습니다." },
    { key = "thai", font = "standard", text = THAI, narrow = THAI },
    { key = "hebrew", font = "standard", text = "איום: הטנק מחזיק את האויב 123" },
    { key = "arabic", font = "standard", text = "التهديد: الدبابة تمسك العدو 123" },
    { key = "hindi", font = "standard", text = "ख़तरा: टैंक दुश्मन को रोकता है, क्षत्रिय, किताब" },
    { key = "game", font = "standard", text = "Threat Угроза Απειλή Mối đe dọa Ș ț" },
}
-- What the owner can note per row (`/atwp note P18 <row> <outcome>`): every sample row, the family line and the two
-- narrow boxes. ok; boxes (empty squares); reversed (right-to-left text in the wrong order); apart (letters not joined,
-- marks on top of each other or in the wrong place); wrap (a narrow box breaks in a wrong place or runs out of it).
local OUTCOMES = { ok = true, boxes = true, reversed = true, apart = true, wrap = true }
local NOTE_ROWS = { family = true, ["thai-narrow"] = true, ["japanese-narrow"] = true }
for _, row in ipairs(SAMPLES) do
    NOTE_ROWS[row.key] = true
end

----------------------------------------------------------------------------------------------------------------------
-- Answers
----------------------------------------------------------------------------------------------------------------------

--- One answer as text: "true", "false", "nil", "secret", "missing", "error", or the kind of anything else.
local function answer(ok, v)
    if not ok then
        return v == "API missing" and "missing" or "error"
    end
    local kind, value = Describe(v)
    if kind == "boolean" then
        return value and "true" or "false"
    end
    return kind
end

--- A readable string (not secret, not empty), or nil.
local function plainString(v)
    if not IsSecret(v) and type(v) == "string" and v ~= "" then
        return v
    end
end

--- A width or a count rounded to 0.1, or the kind of the answer.
local function measure(ok, v)
    if ok then
        local kind, value = Describe(v)
        if kind == "number" then
            return value
        end
        return kind
    end
    return v == "API missing" and "missing" or "error"
end

--- The file name of a font path, never its folder: "Fonts\\FRIZQT__.TTF" -> "FRIZQT__.TTF".
local function fileName(path)
    path = plainString(path)
    if not path then
        return nil
    end
    local name = path:match("([^\\/]+)$") or path
    return name:sub(1, NAME_MAX)
end

--- A locale code as the client gives it ("enUS"), or nil when the text has another form.
local function localeCode(v)
    v = plainString(v)
    if v and v:find("^%l%l%u%u$") then
        return v
    end
end

--- The form of a locale text (letters as l or U, digits as 9, the rest kept) and its language-region code, so that
--- an OS locale is recorded as "ll-UU itIT" and never as a longer free text (Q120).
local function localeForm(v)
    v = plainString(v)
    if not v then
        return nil, nil
    end
    local form = v:sub(1, 16):gsub("%l", "l"):gsub("%u", "U"):gsub("%d", "9"):gsub("[^lU9%-_.@ ]", "?")
    local language, region = v:match("^(%a%a)[%-_]?(%a%a)")
    local code = language and (language:lower() .. region:upper()) or nil
    return form, code
end

----------------------------------------------------------------------------------------------------------------------
-- The probe's own font strings (never a font object of the game is written)
----------------------------------------------------------------------------------------------------------------------

local tester -- a hidden frame of the probe with one font string per use

local function testFrame()
    if tester then
        return tester
    end
    local ok, f = Call(CreateFrame, "Frame", nil, rawget(_G, "UIParent"))
    if not ok or type(f) ~= "table" then
        return nil
    end
    Call(f.Hide, f)
    tester = { frame = f, strings = {} }
    return tester
end

--- A font string of the hidden test frame (one per name, reused).
local function testString(name)
    local t = testFrame()
    if not t then
        return nil
    end
    if not t.strings[name] then
        local ok, fs = Call(t.frame.CreateFontString, t.frame, nil, "OVERLAY")
        if not ok or type(fs) ~= "table" then
            return nil
        end
        t.strings[name] = fs
    end
    return t.strings[name]
end

--- SetFont on a font string of the probe: "true", "false", "error", "missing"...
local function setFont(fs, path)
    if not fs or not path then
        return "missing"
    end
    return answer(Call(fs.SetFont, fs, path, SIZE, ""))
end

--- The client's STANDARD_TEXT_FONT path (an interface global the dump does not list), or the game's default file.
local function standardFont()
    return plainString(rawget(_G, "STANDARD_TEXT_FONT")) or (GAME_FONTS .. "FRIZQT__.TTF")
end

--- The path of the font a sample row is drawn with on this client (SPEC-08 section 11 gives each script its font).
local function rowFont(row, clientAlphabet)
    if row.font == "addon" then
        return ADDON_FONTS .. row.file
    elseif row.font == "game" then
        if row.alphabet == clientAlphabet then
            return standardFont()
        end
        return GAME_FONTS .. row.file
    end
    return standardFont()
end

--- Sets the row's font on `fs`; when it does not load, the client's standard font (so that the text still shows).
--- Returns the answer of SetFont for the row's own font and the file name actually used.
local function applyRowFont(fs, row, clientAlphabet)
    local path = rowFont(row, clientAlphabet)
    local loaded = setFont(fs, path)
    if loaded ~= "true" then
        local fallback = standardFont()
        setFont(fs, fallback)
        return loaded, fileName(fallback) .. " (fallback)"
    end
    return loaded, fileName(path)
end

--- Draws `text` on `fs` and measures it: width, and with `width` the number of lines in a box that wide.
local function draw(fs, text, width)
    Call(fs.SetWordWrap, fs, width ~= nil)
    Call(fs.SetWidth, fs, width or 0)
    Call(fs.SetText, fs, text)
    local w = measure(Call(fs.GetStringWidth, fs))
    local lines = width and measure(Call(fs.GetNumLines, fs)) or nil
    return w, lines
end

----------------------------------------------------------------------------------------------------------------------
-- The five parts
----------------------------------------------------------------------------------------------------------------------

--- The locale codes of a call that may answer several (GetAvailableLocales): codes, "secret <n>", "other <n>", "none"
--- or the kind of a failed call.
local function codesFrom(ok, ...)
    if not ok then
        return { answer(false, (...)) }
    end
    local codes, secret, other = {}, 0, 0
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        local code = localeCode(v)
        if code and #codes < MAX_CODES then
            codes[#codes + 1] = code
        elseif IsSecret(v) then -- a secret is only counted, never compared (PRB-02)
            secret = secret + 1
        elseif v ~= nil then
            other = other + 1
        end
    end
    if #codes == 0 and secret == 0 and other == 0 then
        codes[1] = "none"
    end
    if secret > 0 then
        codes[#codes + 1] = "secret " .. secret
    end
    if other > 0 then
        codes[#codes + 1] = "other " .. other
    end
    return codes
end

local function readLocale()
    local okLocale, locale = Call(rawget(_G, "GetLocale"))
    local r = { locale = localeCode(locale) or answer(okLocale, locale) }
    local available = rawget(_G, "GetAvailableLocales")
    r.available = table.concat(codesFrom(Call(available, false)), " ")
    r.availableAll = table.concat(codesFrom(Call(available, true)), " ")
    local okOS, osLocale = Call(rawget(_G, "GetOSLocale"))
    local form, code = localeForm(osLocale)
    r.os = form and (form .. " " .. tostring(code or "?")) or answer(okOS, osLocale)
    local okIntl, intl = Call(API("C_Intl", "GetCurrentLocale"))
    form, code = localeForm(intl)
    r.intl = form and (form .. " " .. tostring(code or "?")) or answer(okIntl, intl)
    return r
end

--- Enum.FontAlphabet as a list of {name, value}, sorted by value (the dump does not give the values, PRB-05).
local function alphabets()
    local enum = API("Enum", "FontAlphabet")
    local list = {}
    if type(enum) ~= "table" then
        return list, enum == nil and "absent" or type(enum)
    end
    for name, value in pairs(enum) do
        if type(name) == "string" and not IsSecret(value) and type(value) == "number" and #list < MAX_CODES then
            list[#list + 1] = { name = name:sub(1, NAME_MAX), value = value }
        end
    end
    table.sort(list, function(a, b)
        if a.value ~= b.value then
            return a.value < b.value
        end
        return a.name < b.name
    end)
    return list, #list > 0 and "table" or "empty"
end

--- The value of the alphabet called `wanted` (case ignored: "roman", "russian"...), or nil.
local function alphabetValue(list, wanted)
    for _, a in ipairs(list) do
        if a.name:lower() == wanted then
            return a.value
        end
    end
end

local function loadFiles(folder, files)
    local result = {}
    for i, file in ipairs(files) do
        result[i] = { file = file, loaded = setFont(testString("load"), folder .. file) }
    end
    return result
end

local function readFonts()
    local r = { globals = {}, perAlphabet = {} }
    for _, name in ipairs(GLOBAL_FONTS) do
        local v = rawget(_G, name)
        r.globals[#r.globals + 1] = name .. " " .. (fileName(v) or answer(true, v))
    end
    local list, state = alphabets()
    r.alphabetState = state
    local names = {}
    for _, a in ipairs(list) do
        names[#names + 1] = a.name .. " " .. a.value
    end
    r.alphabets = #names > 0 and table.concat(names, ", ") or state
    -- The file GameFontNormal uses for each alphabet: GetFontObjectForAlphabet, then GetFont (read only).
    local base = rawget(_G, "GameFontNormal")
    for _, a in ipairs(list) do
        local text
        if type(base) == "table" then
            local ok, object = Call(base.GetFontObjectForAlphabet, base, a.value)
            if ok and not IsSecret(object) and type(object) == "table" then
                local okFile, file = Call(object.GetFont, object)
                text = fileName(file) or answer(okFile, file)
            else
                text = answer(ok, object)
            end
        else
            text = "no GameFontNormal"
        end
        r.perAlphabet[#r.perAlphabet + 1] = a.name .. " " .. text
    end
    local okFonts, fonts = Call(rawget(_G, "GetFonts"))
    if okFonts and not IsSecret(fonts) and type(fonts) == "table" then
        r.fontObjects = #fonts
    else
        r.fontObjects = answer(okFonts, fonts)
    end
    r.game = loadFiles(GAME_FONTS, GAME_FILES)
    r.addon = loadFiles(ADDON_FONTS, ADDON_FILES)
    return r, list
end

local familyObject, familyState -- the probe's own font family, made once per session

--- The font family of the probe (Outfit for Roman, Noto Sans for Russian) and the mixed line measured three ways.
local function readFamily(list)
    if not familyObject and not familyState then
        local roman, russian = alphabetValue(list, "roman"), alphabetValue(list, "russian")
        local create = rawget(_G, "CreateFontFamily")
        if not roman or not russian then
            familyState = "no Roman or Russian value in Enum.FontAlphabet"
        elseif type(create) ~= "function" then
            familyState = "CreateFontFamily missing"
        else
            local ok, object = Call(create, FAMILY_NAME, {
                { alphabet = roman, file = ADDON_FONTS .. "Outfit-Regular.ttf", height = SIZE, flags = "" },
                { alphabet = russian, file = ADDON_FONTS .. "NotoSans-Regular.ttf", height = SIZE, flags = "" },
            })
            if ok and not IsSecret(object) and type(object) == "table" then
                familyObject = object
            else
                familyState = "CreateFontFamily " .. answer(ok, object)
            end
        end
    end
    local r = { state = familyState or "made" }
    if familyObject then
        local fs = testString("family")
        if fs then
            Call(fs.SetFontObject, fs, familyObject)
            r.whole = draw(fs, MIXED_LATIN .. MIXED_CYRILLIC)
        end
    end
    local latin, cyrillic = testString("latin"), testString("cyrillic")
    r.latinLoaded = setFont(latin, ADDON_FONTS .. "Outfit-Regular.ttf")
    r.cyrillicLoaded = setFont(cyrillic, ADDON_FONTS .. "NotoSans-Regular.ttf")
    if r.latinLoaded == "true" then
        r.latin = draw(latin, MIXED_LATIN)
    end
    if r.cyrillicLoaded == "true" then
        r.cyrillic = draw(cyrillic, MIXED_CYRILLIC)
    end
    if type(r.whole) == "number" and type(r.latin) == "number" and type(r.cyrillic) == "number" then
        r.difference = math.floor((r.whole - r.latin - r.cyrillic) * 10 + 0.5) / 10
    end
    return r
end

local function readSamples(clientAlphabet)
    local rows = {}
    for i, row in ipairs(SAMPLES) do
        local fs = testString("row" .. i)
        if fs then
            local loaded, used = applyRowFont(fs, row, clientAlphabet)
            local width = draw(fs, row.text)
            local r = { key = row.key, loaded = loaded, file = used, width = width }
            if row.narrow then
                local box = testString("narrow" .. i)
                applyRowFont(box, row, clientAlphabet)
                local _, lines = draw(box, row.narrow, NARROW)
                r.lines = lines
            end
            rows[#rows + 1] = r
        else
            rows[#rows + 1] = { key = row.key, loaded = "no font string" }
        end
    end
    return rows
end

--- Positional placeholders of string.format: "yes" (answers "b a"), "other <text>", or "error <text>" (Q121).
local function readFormat()
    local ok, text = pcall(string.format, "%2$s %1$s", "a", "b")
    if not ok then
        return "error " .. Probe.Scrub(tostring(text)):sub(1, 80)
    end
    if IsSecret(text) then
        return "secret"
    end
    if text == "b a" then
        return "yes"
    end
    return "other " .. tostring(text):sub(1, 16)
end

----------------------------------------------------------------------------------------------------------------------
-- The record of this client
----------------------------------------------------------------------------------------------------------------------

--- The client language of now (GetLocale), "unknown" when it cannot be read.
local function clientLocale()
    return localeCode(select(2, Call(rawget(_G, "GetLocale")))) or "unknown"
end

--- The saved record of one client language (at most MAX_CLIENTS: a further one reuses "other").
local function clientRecord(locale)
    local clients = sub(store("p18"), "clients")
    if clients[locale] == nil and #sortedKeys(clients) >= MAX_CLIENTS then
        locale = "other"
    end
    return sub(clients, locale), locale
end

--- Reads every part on this client and saves it in the client's record.
local function collect()
    local c = stamp("P18")
    local locale = clientLocale()
    local record = clientRecord(locale)
    local clientAlphabet = CLIENT_ALPHABET[locale] or "roman"
    record.code = c.code
    record.locale = readLocale()
    local fonts, list = readFonts()
    record.fonts = fonts
    record.family = readFamily(list)
    record.samples = readSamples(clientAlphabet)
    record.format = readFormat()
    record.alphabet = clientAlphabet
    record.reads = (record.reads or 0) + 1
    return record, locale
end

local function loadedCount(files)
    local n = 0
    for _, f in ipairs(files or {}) do
        if f.loaded == "true" then
            n = n + 1
        end
    end
    return n
end

local function sampleRow(record, key)
    for _, r in ipairs(record.samples or {}) do
        if r.key == key then
            return r
        end
    end
end

----------------------------------------------------------------------------------------------------------------------
-- The samples window (`/atwp show P18`): a frame of the probe, fixed texts only
----------------------------------------------------------------------------------------------------------------------

local window

local function label(parent, text, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    return fs
end

local function narrowBox(parent, row, clientAlphabet, x, y)
    local box = CreateFrame("Frame", nil, parent)
    box:SetSize(NARROW + 8, 72)
    box:SetPoint("TOPLEFT", x, y)
    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.15, 0.15, 0.25, 0.9)
    local fs = box:CreateFontString(nil, "OVERLAY")
    fs:SetPoint("TOPLEFT", 4, -4)
    fs:SetJustifyH("LEFT")
    applyRowFont(fs, row, clientAlphabet)
    draw(fs, row.narrow, NARROW)
    return box
end

local function createWindow(clientAlphabet)
    local template = rawget(_G, "BackdropTemplateMixin") and "BackdropTemplate" or nil
    local f = CreateFrame("Frame", nil, UIParent, template)
    local rowHeight = 24
    f:SetSize(800, 96 + (#SAMPLES + 1) * rowHeight + 96)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    if f.SetBackdrop then
        f:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true, tileSize = 32, edgeSize = 32,
            insets = { left = 8, right = 8, top = 8, bottom = 8 },
        })
    end
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", 0, -14)
    title:SetText("AzTw Probe P18 samples (drag to move)")
    label(f, "For each line: /atwp note P18 <row> ok, boxes, reversed, apart or wrap (the row is the name on the left)",
        18, -36)
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    local y = -60
    for _, row in ipairs(SAMPLES) do
        label(f, row.key, 18, y - 2)
        local fs = f:CreateFontString(nil, "OVERLAY")
        fs:SetPoint("TOPLEFT", 160, y)
        fs:SetJustifyH("LEFT")
        local loaded, used = applyRowFont(fs, row, clientAlphabet)
        draw(fs, row.text)
        if loaded ~= "true" then
            label(f, "(" .. tostring(used) .. ")", 640, y - 2)
        end
        y = y - rowHeight
    end
    label(f, "family", 18, y - 2)
    if familyObject then
        local fs = f:CreateFontString(nil, "OVERLAY")
        fs:SetPoint("TOPLEFT", 160, y)
        fs:SetFontObject(familyObject)
        fs:SetText(MIXED_LATIN .. " " .. MIXED_CYRILLIC .. " (Latin in Outfit, Cyrillic in Noto Sans)")
    else
        label(f, "(" .. tostring(familyState) .. ")", 160, y - 2)
    end
    y = y - rowHeight - 8
    local k = 0
    for _, row in ipairs(SAMPLES) do
        if row.narrow then
            local x = 18 + k * 320
            label(f, row.key .. "-narrow", x, y - 2)
            narrowBox(f, row, clientAlphabet, x + 130, y)
            k = k + 1
        end
    end
    return f
end

local function showSamples()
    local record = collect()
    -- Made once per session (a frame cannot be destroyed): `/reload` after installing a font, then show it again.
    window = window or createWindow(record.alphabet)
    window:Show()
    out("P18: samples shown; note each row: /atwp note P18 <row> ok|boxes|reversed|apart|wrap (rows: greek, " ..
        "cyrillic, vietnamese, romanian, japanese, hans, hant, korean, thai, hebrew, arabic, hindi, game, family, " ..
        "thai-narrow, japanese-narrow)")
end

-- /atwp show P18: the samples window. Another check may add its own `show`: it is kept and called for other ids.
local plainShow = Probe.commands.show
Probe.commands.show = function(arg, rest)
    if tostring(arg):upper() == "P18" then
        local ok, err = pcall(showSamples)
        if not ok then
            out("P18 show error: " .. Probe.Scrub(tostring(err)))
        end
    elseif plainShow then
        plainShow(arg, rest)
    else
        out("usage: /atwp show P18")
    end
end

-- /atwp note P18 <row> <outcome>: the owner's look at one row, saved for the client language of now (the last note of
-- a row wins, so that a mistake can be corrected).
table.insert(Probe.noteHooks, function(id, text)
    if id ~= "P18" or IsSecret(text) or type(text) ~= "string" then
        return
    end
    local row, outcome = text:lower():match("^%s*([%a%-]+)%s+(%a+)")
    if not row or not NOTE_ROWS[row] or not OUTCOMES[outcome] then
        out("P18: the note is kept as text; for the verdict write /atwp note P18 <row> ok|boxes|reversed|apart|wrap")
        return
    end
    local record = clientRecord(clientLocale())
    sub(record, "notes")[row] = outcome
    out("P18: " .. row .. " noted as " .. outcome .. " for this client")
end)

----------------------------------------------------------------------------------------------------------------------
-- The verdict (SPEC-08 P18)
----------------------------------------------------------------------------------------------------------------------

local function judge()
    local clients = store("p18").clients or {}
    local notSupported, partial, todo, reopen, seen = {}, {}, {}, {}, {}
    local addonLoaded = false
    for _, locale in ipairs(sortedKeys(clients)) do
        local record = clients[locale]
        local notes = record.notes or {}
        if loadedCount((record.fonts or {}).addon) > 0 then
            addonLoaded = true
        end
        for _, row in ipairs(SAMPLES) do
            local r = sampleRow(record, row.key) or {}
            local note = notes[row.key]
            -- A note counts only when the row was drawn in its own font on that client.
            if note and r.loaded == "true" then
                seen[row.key] = seen[row.key] or {}
                seen[row.key][note] = true
                if row.shipped == "game" and note == "ok" then
                    seen[row.key].okOwn = seen[row.key].okOwn or row.alphabet == record.alphabet
                end
                if not row.shipped and note == "ok" then
                    reopen[#reopen + 1] = row.key .. " (" .. locale .. ")"
                end
            end
            if row.shipped == "game" and r.loaded ~= nil and r.loaded ~= "true" and row.alphabet ~= record.alphabet then
                partial[#partial + 1] = row.key .. " does not load on the " .. locale .. " client"
            end
        end
    end
    for _, row in ipairs(SAMPLES) do
        local s = seen[row.key] or {}
        if row.shipped == "addon" then
            if s.boxes or s.reversed then
                notSupported[#notSupported + 1] = row.key .. (s.boxes and " boxes" or " reversed")
            elseif s.apart or s.wrap then
                partial[#partial + 1] = row.key .. (s.apart and " apart" or " wrap")
            elseif not s.ok then
                todo[#todo + 1] = row.key
            end
        elseif row.shipped == "game" then
            if s.boxes or s.reversed or s.apart or s.wrap then
                partial[#partial + 1] = row.key .. " not ok with the game's font"
            elseif not s.okOwn then
                todo[#todo + 1] = row.key .. " (ok on its own client)"
            end
        end
    end
    local details = {}
    for _, locale in ipairs(sortedKeys(clients)) do
        local record = clients[locale]
        local fonts, family = record.fonts or {}, record.family or {}
        details[#details + 1] = string.format("%s: available %s; game files loading %d of %d; addon fonts %d of %d; " ..
            "family %s, difference %s; format %s; notes %s", locale, tostring((record.locale or {}).available),
            loadedCount(fonts.game), #(fonts.game or {}), loadedCount(fonts.addon), #(fonts.addon or {}),
            tostring(family.state), tostring(family.difference or "-"), tostring(record.format),
            countsText(record.notes))
    end
    local text = #details > 0 and table.concat(details, " | ") or "no run yet"
    if #reopen > 0 then
        text = text .. " | excluded scripts noted ok (Q118 reopens): " .. table.concat(reopen, ", ")
    end
    -- Without the addon's fonts no shipped row is drawn in its own font: nothing can be judged yet.
    if not addonLoaded then
        return "todo", "the addon's fonts did not load: install Azeroth Threatwarden next to the probe and run P18 " ..
            "again" .. (#partial > 0 and (" (meanwhile: " .. table.concat(partial, "; ") .. ")") or "") .. ". " .. text
    end
    if #notSupported > 0 then
        return "not supported", "an addon font fails a language section 11 ships: " ..
            table.concat(notSupported, ", ") .. ". " .. text
    end
    if #partial > 0 then
        return "partial", table.concat(partial, "; ") .. ". " .. text
    end
    if #todo > 0 then
        return "todo", "still needed: /atwp show P18 and a note for " .. table.concat(todo, ", ") .. ". " .. text
    end
    return "supported", "every shipped script reads in its font. " .. text
end

Probe:Register("P18", "Languages and fonts of the client (interface translations)", function()
    local record, locale = collect()
    local fonts, family = record.fonts, record.family
    Probe:Log("P18", string.format("reading %d on %s: locale %s; game files %d of %d; addon fonts %d of %d; family %s; " ..
        "format %s", record.reads, locale, tostring(record.locale.locale), loadedCount(fonts.game), #fonts.game,
        loadedCount(fonts.addon), #fonts.addon, tostring(family.state), tostring(record.format)))
    out(string.format("P18 now [%s]: client %s, available %s; game font files loading %d of %d; addon fonts %d of " ..
        "%d; family %s; string.format positional %s. /atwp show P18 for the samples", tostring(record.code), locale,
        tostring(record.locale.available), loadedCount(fonts.game), #fonts.game, loadedCount(fonts.addon),
        #fonts.addon, tostring(family.state), tostring(record.format)))
    return judge()
end)

----------------------------------------------------------------------------------------------------------------------
-- Export and reset
----------------------------------------------------------------------------------------------------------------------

local function filesText(files)
    local parts = {}
    for _, f in ipairs(files or {}) do
        parts[#parts + 1] = f.file .. " " .. tostring(f.loaded)
    end
    return #parts > 0 and table.concat(parts, ", ") or "-"
end

table.insert(Probe.exportHooks, function()
    local clients = store("p18").clients or {}
    local lines = { "-- P18 per client language (the samples' rows: " .. #SAMPLES .. ", narrow box " .. NARROW ..
        ", size " .. SIZE .. ")" }
    for _, locale in ipairs(sortedKeys(clients)) do
        local r = clients[locale]
        local l, fonts, family = r.locale or {}, r.fonts or {}, r.family or {}
        lines[#lines + 1] = string.format("%s [%s] readings %d: GetLocale %s; available %s; available all %s; OS %s; " ..
            "C_Intl %s; format %s", locale, tostring(r.code), r.reads or 0, tostring(l.locale), tostring(l.available),
            tostring(l.availableAll), tostring(l.os), tostring(l.intl), tostring(r.format))
        lines[#lines + 1] = string.format("%s fonts: %s; FontAlphabet %s; GameFontNormal per alphabet %s; GetFonts %s",
            locale, table.concat(fonts.globals or {}, ", "), tostring(fonts.alphabets),
            #(fonts.perAlphabet or {}) > 0 and table.concat(fonts.perAlphabet, ", ") or "-",
            tostring(fonts.fontObjects))
        lines[#lines + 1] = locale .. " game files: " .. filesText(fonts.game)
        lines[#lines + 1] = locale .. " addon fonts: " .. filesText(fonts.addon)
        lines[#lines + 1] = string.format("%s family: %s; whole %s, Outfit part %s (%s), Noto Sans part %s (%s), " ..
            "difference %s", locale, tostring(family.state), tostring(family.whole or "-"),
            tostring(family.latin or "-"), tostring(family.latinLoaded), tostring(family.cyrillic or "-"),
            tostring(family.cyrillicLoaded), tostring(family.difference or "-"))
        local rows = {}
        for _, s in ipairs(r.samples or {}) do
            rows[#rows + 1] = string.format("%s %s %s width %s%s", s.key, tostring(s.file or "-"), tostring(s.loaded),
                tostring(s.width or "-"), s.lines and (" narrow lines " .. tostring(s.lines)) or "")
        end
        lines[#lines + 1] = locale .. " samples: " .. (#rows > 0 and table.concat(rows, "; ") or "-")
        lines[#lines + 1] = locale .. " notes: " .. countsText(r.notes)
    end
    return lines
end)

table.insert(Probe.resetHooks, function()
    Probe.DB().p18 = nil
end)
