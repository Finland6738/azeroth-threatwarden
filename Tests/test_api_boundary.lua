-- The door to the game (SPEC-01 ARC-02; ADR 0045; CLAUDE.md "every game API goes through Core/Compat.lua and the files of
-- Core/Compat/"): no file of the addon but those of COMPAT_FILES names a game API. Below, "Compat" is all of them. Files
-- of UI/ may make frames (CreateFrame, CreateFont: the client's interface toolkit, SPEC-01 §8.2 ui.CreateFrame) and call
-- the methods of their own frames; everything else of the client, data and interface code alike (GameTooltip, UIParent,
-- UISpecialFrames), comes through Compat.
--
-- How: the code of each file without comments and strings is split into names; a name that is not a field (after `.`
-- or `:`, except `_G.`) is refused when the mock client defines it as a global (the game API the mock imitates, from
-- the dump) or when it looks like a game API the mock does not have yet (C_*, Unit*, Get*, Is*, ...). The plain Lua
-- library, the client's Lua helpers (format, wipe, tinsert...) and the addon's own globals are allowed.

local ADDON = "AzerothThreatwarden/"
-- The modules, the drawn plates (ADR 0026) and Vigilwarden (ADR 0031, VW-02): their files are scanned like the core's,
-- their UI/ like the core's UI/.
local MODULE, VIGIL = "AzerothThreatwarden_Plateswarden/", "AzerothThreatwarden_Vigilwarden/"
-- The What's new popup (ADR 0036) is loaded on demand: addonFiles() asks for it, and for the folders of the
-- legend (ADR 0041) and of the reports (ADR 0043), or their files would never be scanned.
local NEWS = "AzerothThreatwarden_News/"
local LEGEND, REPORTS = "AzerothThreatwarden_Legend/", "AzerothThreatwarden_Reports/"
local FOLDERS = { ADDON, MODULE, VIGIL, NEWS, LEGEND, REPORTS }
local function under(name, sub)
	for _, folder in ipairs(FOLDERS) do if name:find("^" .. folder .. sub) then return true end end
	return false
end
local function ownFile(name) return under(name, "") end
local function uiFile(name) return under(name, "UI/") end

-- The files of Compat (ADR 0045), each by name and in load order: a new file of Core/Compat/ is refused until it is written here.
local COMPAT = ADDON .. "Core/Compat.lua"
local COMPAT_FILES = { COMPAT, ADDON .. "Core/Compat/Catalogue.lua", ADDON .. "Core/Compat/Client.lua", ADDON .. "Core/Compat/Units.lua",
	ADDON .. "Core/Compat/Spells.lua", ADDON .. "Core/Compat/Plates.lua", ADDON .. "Core/Compat/Player.lua", ADDON .. "Core/Compat/Range.lua" }
local IS_COMPAT = {}
for _, name in ipairs(COMPAT_FILES) do IS_COMPAT[name] = true end
-- The text of them all, one after the other: what must be there once is there once in the whole of it.
local function compatSource()
	local texts = {}
	for i, name in ipairs(COMPAT_FILES) do texts[i] = Mock.ReadSource(name) end
	return table.concat(texts, "\n")
end

-- The plain Lua library and the client's Lua helpers (Libs/AzerothKit/Mock/environment.lua): not game API.
local LUA = {}
for name in ([[
	_G assert error ipairs pairs next pcall xpcall select tonumber tostring type unpack rawget rawset rawequal
	setmetatable getmetatable getfenv setfenv collectgarbage newproxy loadstring string table math coroutine os
	format gsub gmatch strfind strlower strupper strsub strlen strmatch strrep strbyte strchar strtrim strsplit strjoin
	strlenutf8 max min floor ceil abs tinsert tremove wipe tContains CopyTable Mixin CreateFromMixins LibStub
	sort mod sqrt deg exp frexp ldexp log log10 rad random sin cos tan PI strrev foreach foreachi getn
]]):gmatch("%S+") do LUA[name] = true end

-- What files of UI/ may name besides: they make frames.
local UI_ONLY = { CreateFrame = true, CreateFont = true }

-- Names shaped like a game API, for the ones the mock does not imitate.
local SHAPES = { "^C_%u", "^Unit%u", "^Get%u", "^Is%u", "^Can%u", "^Has%u", "^Should%u", "^Play%u", "^Reload%u",
	"^Enum$", "^WOW_PROJECT_" }

local KEYWORDS = {}
for word in ([[and break do else elseif end false for function if in local nil not or repeat return then true until
	while]]):gmatch("%S+") do KEYWORDS[word] = true end

-- The source with comments and strings blanked out (new lines kept, so line numbers stay right). `strings`: the strings
-- stay, for what Compat names as text (Resolve("...")).
local function codeOnly(source, strings)
	local out, i, n = {}, 1, #source
	local function blank(s) return (s:gsub("[^\n]", " ")) end
	while i <= n do
		local c = source:sub(i, i)
		local longOpen = source:match("^%-%-%[(=*)%[", i) or source:match("^%[(=*)%[", i)
		if source:sub(i, i + 1) == "--" and longOpen then
			local close = "]" .. longOpen .. "]"
			local _, e = source:find(close, i, true)
			e = e or n
			out[#out + 1] = blank(source:sub(i, e))
			i = e + 1
		elseif source:sub(i, i + 1) == "--" then
			local e = source:find("\n", i, true) or (n + 1)
			out[#out + 1] = blank(source:sub(i, e - 1))
			i = e
		elseif c == "[" and longOpen then
			local close = "]" .. longOpen .. "]"
			local _, e = source:find(close, i + 2 + #longOpen, true)
			e = e or n
			out[#out + 1] = strings and source:sub(i, e) or " " .. blank(source:sub(i + 1, e - 1)) .. " "
			i = e + 1
		elseif c == '"' or c == "'" then
			local j = i + 1
			while j <= n do
				local d = source:sub(j, j)
				if d == "\\" then j = j + 2
				elseif d == c or d == "\n" then break
				else j = j + 1 end
			end
			out[#out + 1] = strings and source:sub(i, j) or c .. blank(source:sub(i + 1, j - 1)) .. c
			i = j + 1
		else
			out[#out + 1] = c
			i = i + 1
		end
	end
	return table.concat(out)
end

-- { { line, name } } of the names of `source` that are not fields.
local function globalNames(source)
	local code = codeOnly(source)
	local found, line, last = {}, 1, 1
	for pos, name in code:gmatch("()([%a_][%w_]*)") do
		local _, newlines = code:sub(last, pos):gsub("\n", "")
		line, last = line + newlines, pos + 1
		local j = pos - 1
		while j > 0 and code:sub(j, j):match("%s") do j = j - 1 end
		local before, beforeThat = code:sub(j, j), code:sub(j - 1, j - 1)
		local isField = before == ":" or (before == "." and beforeThat ~= ".")
		if before == "." and code:sub(math.max(1, j - 12), j):match("[^%w_]_G%s*%.$") then isField = false end
		local isNumber = code:sub(pos - 1, pos - 1):match("%d") ~= nil
		if not isField and not isNumber and not KEYWORDS[name] then found[#found + 1] = { line, name } end
	end
	return found
end

-- The game's global names as the mock client defines them, minus the Lua ones and the addon's own.
local function gameNames()
	local own = {}
	for _, name in ipairs(Mock.NewGlobals()) do own[name] = true end
	local names = {}
	for name in pairs(_G) do
		if type(name) == "string" and not LUA[name] and not own[name] and not name:find("^AzerothThreatwarden") then
			names[name] = true
		end
	end
	return names
end

local function refused(name, game, isUI)
	if LUA[name] or (isUI and UI_ONLY[name]) then return false end
	if game[name] then return true end
	for _, shape in ipairs(SHAPES) do
		if name:find(shape) then return true end
	end
	return false
end

-- "file:line: name" for every game API a source names.
local function violations(file, source, game, isUI)
	local out, seen = {}, {}
	for _, hit in ipairs(globalNames(source)) do
		local key = hit[1] .. ":" .. hit[2]
		if refused(hit[2], game, isUI) and not seen[key] then
			seen[key] = true
			out[#out + 1] = file .. ":" .. key
		end
	end
	return out
end

local function addonFiles()
	C_AddOns.LoadAddOn((NEWS:gsub("/", "")))
	for _, folder in ipairs({ LEGEND, REPORTS }) do C_AddOns.LoadAddOn((folder:gsub("/", ""))) end
	local files = {}
	for _, name in ipairs(Mock.loadedFiles) do
		if ownFile(name) and not name:find("/Libs/", 1, true) and name:match("%.lua$") then
			files[#files + 1] = name
		end
	end
	return files
end

describe("the door to the game (ARC-02)", function()
	it("reads the files of every folder, those loaded on demand too", function()
		local files = {}
		for _, file in ipairs(addonFiles()) do files[file] = true end
		for _, name in ipairs({ MODULE .. "UI/Plates.lua", VIGIL .. "UI/VigilPanel.lua", NEWS .. "UI/News.lua",
			LEGEND .. "UI/Legend.lua", REPORTS .. "Data/Export.lua", REPORTS .. "UI/ReplayWindow.lua" }) do truthy(files[name], name) end
	end)

	it("no file of UI/ names a game API", function()
		local game, problems, scanned = gameNames(), {}, 0
		for _, file in ipairs(addonFiles()) do
			if uiFile(file) then
				scanned = scanned + 1
				for _, p in ipairs(violations(file, Mock.ReadSource(file), game, true)) do problems[#problems + 1] = p end
			end
		end
		truthy(scanned >= 1, "UI/DiagnosticsBox.lua at least")
		deepEq(problems, {})
	end)

	it("no other file but those of Compat names one either", function()
		local game, problems, scanned = gameNames(), {}, 0
		for _, file in ipairs(addonFiles()) do
			if not uiFile(file) and not IS_COMPAT[file] then
				scanned = scanned + 1
				for _, p in ipairs(violations(file, Mock.ReadSource(file), game, false)) do problems[#problems + 1] = p end
			end
		end
		truthy(scanned >= 8, "Bus, Locale, the locales, Init, Features, Scheduler, Diagnostics")
		deepEq(problems, {})
	end)

	it("covers the modules of the other mobs (M7.2): MobRisk and MobTracker are checked like the others", function()
		local files = {}
		for _, file in ipairs(addonFiles()) do files[file] = true end
		local game = gameNames()
		for _, name in ipairs({ "Data/MobRisk.lua", "Data/MobTracker.lua" }) do
			truthy(files[ADDON .. name], name .. " is loaded and scanned")
			deepEq(violations(name, Mock.ReadSource(ADDON .. name), game, false), {}, name)
		end
		-- the new client functions they use are named only by Compat
		local compat = compatSource()
		truthy(compat:find("UnitTokenFromGUID", 1, true))
		truthy(compat:find("C_Secrets.CanCompareUnitTokens", 1, true))
	end)

	it("Compat is where the game is named", function()
		local game = gameNames()
		truthy(#violations("Compat", compatSource(), game, false) > 0)
	end)

	it("the files of Compat are the ones of the list, in load order, and leave nothing on ns but Compat (ADR 0045)", function()
		local loaded = {}
		for _, file in ipairs(addonFiles()) do
			if file:find("^" .. ADDON .. "Core/Compat[%./]") then loaded[#loaded + 1] = file end
			if not IS_COMPAT[file] then falsy(Mock.ReadSource(file):find("CompatParts", 1, true), file .. " names the private table") end
		end
		deepEq(loaded, COMPAT_FILES)
		isNil(Mock.ns.CompatParts, "the last file removes the private table")
	end)
end)

describe("the check itself", function()
	local function check(source, isUI)
		local list = violations("x", source, gameNames(), isUI)
		local names = {}
		for _, v in ipairs(list) do names[#names + 1] = v:match("^x:(.*)$") end
		return names
	end

	it("finds direct calls, game tables, constants and _G lookups, with their lines", function()
		deepEq(check([[
local t = GetTime()
C_Timer.After(1, f)
if WOW_PROJECT_ID then print("x") end
local u = _G.UnitName("player")
x = "a" .. GetLocale()
]]), { "1:GetTime", "2:C_Timer", "3:WOW_PROJECT_ID", "3:print", "4:UnitName", "5:GetLocale" })
	end)

	it("finds a game API the mock does not have by its shape", function()
		deepEq(check("local s = C_Nothing.Do() local v = UnitFancy('x') local h = HasSomething()"),
			{ "1:C_Nothing", "1:UnitFancy", "1:HasSomething" })
	end)

	it("allows fields, methods, strings, comments, the Lua library and the addon's names", function()
		deepEq(check([==[
local Compat = ns.Compat
local t = Compat.Now() + frame:GetTime() + obj.UnitName
-- GetTime() in a comment
--[[ UnitName("player") in a long comment ]]
local s = "GetTime()" .. 'C_Timer' .. [[UnitName]]
local n = math.floor(tonumber("1e3")) + #string.format("%d", 1)
AzerothThreatwarden.x = format("%s", tostring(wipe({})))
]==]), {})
	end)

	it("lets only UI/ make frames", function()
		deepEq(check("local f = CreateFrame('Frame')", true), {})
		deepEq(check("local f = CreateFrame('Frame')", false), { "1:CreateFrame" })
		deepEq(check("local p = UIParent local t = GameTooltip", true), { "1:UIParent", "1:GameTooltip" })
	end)
end)

describe("the role profiles (M8.2)", function()
	it("Data/Profiles.lua is loaded and names no game API; the role is read only through Compat", function()
		local files = {}
		for _, file in ipairs(addonFiles()) do files[file] = true end
		truthy(files[ADDON .. "Data/Profiles.lua"])
		deepEq(violations("Data/Profiles.lua", Mock.ReadSource(ADDON .. "Data/Profiles.lua"), gameNames(), false), {})
		local source = Mock.ReadSource(ADDON .. "Data/Profiles.lua")
		falsy(codeOnly(source):find("UnitGroupRolesAssigned", 1, true), "only Compat.Unit.Role")
		truthy(compatSource():find("UnitGroupRolesAssigned", 1, true))
	end)
end)

describe("the heatmap (M8.3, ADR 0021)", function()
	it("UI/RaidOverlay.lua is loaded and names no game API; the frames of the game are named only by Compat",
		function()
		local files = {}
		for _, file in ipairs(addonFiles()) do files[file] = true end
		truthy(files[ADDON .. "UI/RaidOverlay.lua"])
		local game = gameNames()
		for _, name in ipairs({ "UI/RaidOverlay.lua", "UI/ThreatList.lua", "UI/Settings.lua" }) do
			deepEq(violations(name, Mock.ReadSource(ADDON .. name), game, true), {}, name)
		end
		for _, file in ipairs(addonFiles()) do
			if not IS_COMPAT[file] then
				local code = codeOnly(Mock.ReadSource(file))
				for _, prefix in ipairs({ "CompactParty", "CompactRaid", "CompactUnitFrame" }) do
					falsy(code:find(prefix, 1, true), file .. " names no frame of the game")
				end
			end
		end
		truthy(compatSource():find("CompactRaidGroup", 1, true))
	end)

	it("no file of the addon hooks, or calls a function of, the game's frames", function()
		for _, file in ipairs(addonFiles()) do
			local code = codeOnly(Mock.ReadSource(file))
			falsy(code:find("hooksecurefunc", 1, true), file)
			falsy(code:find("CompactUnitFrame_", 1, true), file)
			falsy(code:find("HookScript", 1, true) and file:find("RaidOverlay", 1, true), file)
		end
	end)
end)

describe("zero-clutter (M9.2)", function()
	it("Data/Clutter.lua is loaded, names no game API and makes no frame; group and role only through Compat", function()
		local files = {}
		for _, file in ipairs(addonFiles()) do files[file] = true end
		truthy(files[ADDON .. "Data/Clutter.lua"])
		local source = Mock.ReadSource(ADDON .. "Data/Clutter.lua")
		deepEq(violations("Data/Clutter.lua", source, gameNames(), false), {})
		local code = codeOnly(source)
		for _, name in ipairs({ "UnitGroupRolesAssigned", "IsInRaid", "IsInGroup", "CreateFrame", "RegisterEvent" }) do
			falsy(code:find(name, 1, true), name)
		end
	end)
end)

describe("the threat drop (M12.2, SPEC-04 RS-01, RS-02, RS-07)", function()
	it("Data/ThreatDrop.lua is loaded, names no game API, makes no frame and registers no game event", function()
		local files = {}
		for _, file in ipairs(addonFiles()) do files[file] = true end
		truthy(files[ADDON .. "Data/ThreatDrop.lua"])
		local source = Mock.ReadSource(ADDON .. "Data/ThreatDrop.lua")
		deepEq(violations("Data/ThreatDrop.lua", source, gameNames(), false), {})
		local code = codeOnly(source)
		for _, name in ipairs({ "CreateFrame", "RegisterEvent", "COMBAT_LOG", "UNIT_SPELLCAST", "UNIT_AURA", "UNIT_COMBAT",
			"CombatLogGetCurrentEventInfo", "C_Spell", "C_UnitAuras", "GetSpellInfo", "spellID", "UnitName" }) do
			falsy(code:find(name, 1, true), name)
		end
	end)

	it("adds no API to Compat: the list of APIs is the one of v0.11.0 plus the nameplates of M14.3, the "
		.. "tank questions of M15.2, the spells of M16.3, the tactical reads of M17.3, the game's fonts of M19.2, the signs of M20.2, the icon flash of M20.6 and the range questions "
		.. "of M21.3 and the level range of M21.4, the resting place of M21.5, the ghost of M21.6 and the absence, movement and "
		.. "stealth of M21.7, the drivers of the target buttons of M21.8 and the two questions of the hint behind the camera of M22.3 and the position and the connection of a group member "
		.. "of M22.4 and the crowd control announcement of M24.3 and the What's new popup of M25.3",
		function()
		local count = 0
		for _ in ipairs(Mock.ns.Compat.APIS) do count = count + 1 end
		eq(count, 132, "130 available and 2 missing in the mock, as /atw debug says (66 before M14.3, 80 before M14.4, 81 "
			.. "before M14.6, 82 before M14.7, 83 before M15.2, 85 before M16.3, 92 before M17.3, 97 before the surnames, "
			.. "101 before M19.2, 102 before M20.2, 105 before M20.6, 106 before M21.3, 111 before M21.4, 112 before M21.5, "
			.. "113 before M21.6, 114 before M21.7, 117 before M21.8, 118 before M22.3, 120 before M22.4, 122 before M24.3, 129 before M25.3)")
	end)
end)

describe("the pre-aggro count (M13.3, SPEC-07 PA-03, PA-07, PA-08)", function()
	it("Data/PreAggro.lua is loaded, names no game API and makes no frame", function()
		local files = {}
		for _, file in ipairs(addonFiles()) do files[file] = true end
		truthy(files[ADDON .. "Data/PreAggro.lua"])
		local source = Mock.ReadSource(ADDON .. "Data/PreAggro.lua")
		deepEq(violations("Data/PreAggro.lua", source, gameNames(), false), {})
		local code = codeOnly(source)
		for _, name in ipairs({ "CreateFrame", "OnUpdate", "SetScript", "rawget", "UnitFrame", "hooksecurefunc",
			"SavedVariables", "UnitName", "UnitGUID" }) do
			falsy(code:find(name, 1, true), name)
		end
	end)

	it("names no position, distance, range, speed, camera or plate frame, writes no CVar, registers no plate event",
		function()
		-- the whole file, comments and strings included: not even a name in a comment
		local source = Mock.ReadSource(ADDON .. "Data/PreAggro.lua")
		for _, name in ipairs({ "UnitPosition", "UnitDistanceSquared", "CheckInteractDistance", "UnitInRange",
			"GetUnitSpeed", "IsNamePlateUnitBehindCamera", "BEHIND_CAMERA", "C_NamePlate", "GetNamePlate", "C_Minimap",
			"SetCVar", "C_CVar", "ConsoleExec", "NAME_PLATE_", "UNIT_FLAGS", "UNIT_FACTION" }) do
			falsy(source:find(name, 1, true), "Data/PreAggro.lua names " .. name)
		end
	end)
end)

describe("tactical advice (M17.3, SPEC-04 TA-07, TA-12)", function()
	it("Data/CastWatch.lua is loaded, names no game API, makes no frame and reads no spell or name of the mob", function()
		local files = {}
		for _, file in ipairs(addonFiles()) do files[file] = true end
		truthy(files[ADDON .. "Data/CastWatch.lua"])
		local source = Mock.ReadSource(ADDON .. "Data/CastWatch.lua")
		deepEq(violations("Data/CastWatch.lua", source, gameNames(), false), {})
		local code = codeOnly(source)
		for _, name in ipairs({ "CreateFrame", "OnUpdate", "SetScript", "UnitName", "UnitGUID", "castingSpellID",
			"spellID", "UnitCastingInfo(", "UnitChannelInfo(", "C_UnitAuras", "SavedVariables" }) do
			falsy(code:find(name, 1, true), name)
		end
	end)

	-- UnitPosition has its own rule below (the distance bands): group members only, never an enemy.
	-- The camera's side of a plate has its own rule below (the hint behind the camera): Compat only.
	it("never calls a distance, a speed or the minimap, anywhere", function()
		for _, file in ipairs(addonFiles()) do
			if ownFile(file) then
				local code = codeOnly(Mock.ReadSource(file), true)   -- the strings too: Compat looks names up as text
				for _, name in ipairs({ "UnitDistanceSquared",
					"ClosestUnitPosition", "GetUnitSpeed", "C_Minimap" }) do
					falsy(code:find(name, 1, true), file .. " names " .. name)
				end
			end
		end
	end)
end)

describe("the nameplates (M14.3, SPEC-10 NP-02, NP-04; ADR 0023)", function()
	it("Data/Plates.lua is loaded, names no game API and makes no frame", function()
		local files = {}
		for _, file in ipairs(addonFiles()) do files[file] = true end
		truthy(files[ADDON .. "Data/Plates.lua"])
		local source = Mock.ReadSource(ADDON .. "Data/Plates.lua")
		deepEq(violations("Data/Plates.lua", source, gameNames(), false), {})
		local code = codeOnly(source)
		for _, name in ipairs({ "CreateFrame", "C_NamePlate", "GetNamePlateForUnit", "UnitHealth", "UnitName",
			"SetAlpha", "hooksecurefunc", "HookScript", "rawget", "UnitFrame" }) do
			falsy(code:find(name, 1, true), name)
		end
	end)

	it("no file of the addon names a function of NP-02: no CVar is written, no plate setting changed", function()
		local scanned = 0
		for _, file in ipairs(addonFiles()) do
			scanned = scanned + 1
			local code = codeOnly(Mock.ReadSource(file))
			for _, name in ipairs({ "SetCVar", "C_CVar", "SetNamePlateSize", "SetNamePlateHitTestInsets",
				"SetNamePlateSimplified", "SetHitTestPoints", "SetAllHitTestPoints", "ClearAllHitTestPoints" }) do
				falsy(code:find(name, 1, true), file .. " names " .. name)
			end
		end
		truthy(scanned >= 60)
	end)

	it("the frames of the game's plates and their secrets are named only by Compat", function()
		for _, file in ipairs(addonFiles()) do
			if not IS_COMPAT[file] then
				local code = codeOnly(Mock.ReadSource(file))
				for _, name in ipairs({ "C_NamePlate", "UnitHealth", "UnitCastingInfo", "UnitChannelInfo",
					"UnitCastingDuration", "UnitChannelDuration", "SetTimerDuration", "FromBoolean",
					"IsAddOnLoaded" }) do
					falsy(code:find(name, 1, true), file .. " names " .. name)
				end
			end
		end
		local compat = compatSource()
		truthy(compat:find("C_NamePlate.GetNamePlateForUnit", 1, true))
		truthy(compat:find("SetVertexColorFromBoolean", 1, true))
	end)

	it("hides the game's unit frame only from Compat, with SetAlpha and the guard's two hooks (M14.4, §5)",
		function()
		local compat = codeOnly(compatSource())
		local raw = compatSource()
		-- the hook is resolved by name (a string) once, on SetAlpha; HookScript once, on OnShow
		local _, hooks = raw:gsub('pcall%(hookFn, unitFrame, "SetAlpha", guard%)', "")
		eq(hooks, 1)
		local _, scripts = compat:gsub("HookScript", "")
		eq(scripts, 1, "one HookScript in Compat")
		truthy(raw:find('pcall(unitFrame.HookScript, unitFrame, "OnShow", guard)', 1, true))
		-- the one SetScript of Compat is on its own frame of the unit events (Compat.UnitEvent, M24.3)
		local _, own = raw:gsub('\n\t\tframe:SetScript%("OnEvent", onUnitEvent%)\n', "")
		local _, all = compat:gsub("SetScript", "")
		eq(own, 1)
		eq(all, 1, "one SetScript in Compat")
		for _, name in ipairs({ "SetParent", "ClearAllPoints", "UnregisterAllEvents" }) do
			falsy(compat:find(":" .. name, 1, true) or compat:find("." .. name .. ",", 1, true), "Compat calls " .. name)
		end
		-- the view names no game frame method but on its own frames, and never the unit frame
		local view = codeOnly(Mock.ReadSource(MODULE .. "UI/Plates.lua"))
		for _, name in ipairs({ "UnitFrame", "rawget", "hooksecurefunc", "HookScript", "SetAlpha", "SetParent",
			"ClearAllPoints", "C_NamePlate" }) do
			falsy(view:find(name, 1, true), "UI/Plates.lua names " .. name)
		end
		deepEq(violations("UI/Plates.lua", Mock.ReadSource(MODULE .. "UI/Plates.lua"), gameNames(), true), {})
	end)
end)

describe("class-aware advice (M16.3, SPEC-04 §9.8, CA-08, CA-09; ADR 0024 point 3)", function()
	it("Data/Abilities.lua and Data/AbilityBook.lua are loaded, name no game API and make no frame", function()
		local files = {}
		for _, file in ipairs(addonFiles()) do files[file] = true end
		for _, name in ipairs({ "Data/Abilities.lua", "Data/AbilityBook.lua" }) do
			truthy(files[ADDON .. name], name)
			local source = Mock.ReadSource(ADDON .. name)
			deepEq(violations(name, source, gameNames(), false), {}, name)
			local code = codeOnly(source)
			for _, word in ipairs({ "CreateFrame", "OnUpdate", "SetScript", "C_Spell", "C_SpellBook", "IsPlayerSpell",
				"UnitClassBase", "UNIT_SPELLCAST", "UNIT_AURA", "COMBAT_LOG", "SavedVariables", "Compat.Spell.Name",
				"Compat.Spell.Icon", "FillCooldown", "Scheduler" }) do
				falsy(code:find(word, 1, true), name .. " names " .. word)
			end
		end
		falsy(codeOnly(Mock.ReadSource(ADDON .. "Data/Abilities.lua")):find("Compat", 1, true), "data only")
	end)

	it("the spell calls and the hand-over of the cooldown are named only by Compat", function()
		for _, file in ipairs(addonFiles()) do
			if not IS_COMPAT[file] then
				local code = codeOnly(Mock.ReadSource(file))
				for _, name in ipairs({ "C_Spell.", "C_SpellBook", "IsPlayerSpell", "UnitClassBase",
					"GetSpellCooldownDuration", "SetCooldownFromDurationObject", "HasSecretValues", "IsZero" }) do
					falsy(code:find(name, 1, true), file .. " names " .. name)
				end
			end
		end
		local compat = codeOnly(compatSource())
		local _, hands = compat:gsub("SetCooldownFromDurationObject", "")
		eq(hands, 1, "one hand-over of the cooldown object (Compat.Spell.FillCooldown)")
		for _, name in ipairs({ "CastSpell", "CastShapeshiftForm", "CancelShapeshiftForm", "UseAction", "PickupSpell",
			"RunMacro", "TargetUnit", "SpellStop" }) do
			falsy(compat:find(name, 1, true), "Compat names " .. name)
		end
	end)
end)

-- The positions (owner's decision of 2026-12-13, SPEC-09 Q134, SPEC-11 GD-01, §12.3; ADR 0031): group members only,
-- never an enemy. `UnitPosition` may be named only in Compat, as the entry `range.Member` of Compat.APIS and in
-- one function, Range.Member(unit, ...), which starts by refusing every unit that is not party1-4 or raid1-40 and asks
-- only about `unit` and "player". Returns what breaks this in a source, {} when nothing does.
local MEMBER_TOKENS = [[
local function isMember(unit)
	if IsSecret(unit) or type(unit) ~= "string" then return false end
	return unit:find("^party[1-4]$") ~= nil or unit:find("^raid[1-3]?%d$") ~= nil or unit == "raid40"
end
]]
local MEMBER_GUARD = "^function Range%.Member%(unit[^)]*%)%s*if not isMember%(unit%) then return nil, nil, \"no%-member\" end\n"
local function positionProblems(file, source)
	local code, found = codeOnly(source, true), {}
	local function count(text, pattern) return select(2, text:gsub(pattern, "")) end
	local named = count(code, "UnitPosition") - count(code, "ClosestUnitPosition")   -- that one is refused above
	if named == 0 then return found end
	if not IS_COMPAT[file] then return { "named outside Compat" } end
	local entries = count(code, '{ "range%.Member", "UnitPosition"')
	local body = ("\n" .. code):match("\n(function Range%.Member%(.-\nend)\n") or ""
	if entries + count(body, "UnitPosition") ~= named then found[#found + 1] = "named outside Range.Member" end
	if count(code, "function Range%.Member%(") ~= 1 or not body:find(MEMBER_GUARD) then
		found[#found + 1] = "Range.Member does not start by refusing who is not a group member"
	end
	if not code:find(MEMBER_TOKENS, 1, true) or count(code, "isMember%s*=") + count(code, "function isMember%(") ~= 1 then
		found[#found + 1] = "isMember is not the group's own tokens only"
	end
	if count(body, "[^%w_]unit%s*=[^=]") > 0 then found[#found + 1] = "the unit is changed after the check" end
	-- every mention is a question with its unit written next to it: path("UnitPosition", unit) or (..., "player")
	local asked = count(body, '"UnitPosition", unit%)') + count(body, '"UnitPosition", "player"%)')
	if asked ~= count(body, "UnitPosition") then found[#found + 1] = "asked about another unit" end
	return found
end

describe("the positions of group members (M22.2, SPEC-11 GD-01; ADR 0031, SPEC-09 Q134)", function()
	local GOOD = "local APIS = {\n\t{ \"range.Member\", \"UnitPosition\", check = \"exists\" },\n}\n" ..
		MEMBER_TOKENS .. [[
function Range.Member(unit, steps)
	if not isMember(unit) then return nil, nil, "no-member" end
	local ok, x, y, _, map = Call("UnitPosition", unit)
	local okP, px, py, _, pmap = Call("UnitPosition", "player")
	return between(steps, ok, x, y, map, okP, px, py, pmap)
end
]]
	local function swap(from, to)
		local at, till = GOOD:find(from, 1, true)
		truthy(at, "the sample has " .. from)
		return GOOD:sub(1, at - 1) .. to .. GOOD:sub(till + 1)
	end

	it("no file of the addon asks one, except Compat.Range.Member about a group member", function()
		for _, file in ipairs(addonFiles()) do
			if ownFile(file) and not IS_COMPAT[file] then deepEq(positionProblems(file, Mock.ReadSource(file)), {}, file) end
		end
		deepEq(positionProblems(COMPAT, compatSource()), {}, "Compat, all its files")
	end)

	it("the check accepts the planned function and nothing said in a comment", function()
		deepEq(positionProblems(COMPAT, GOOD), {})
		deepEq(positionProblems(COMPAT, "-- UnitPosition is asked of nobody\n"), {})
	end)

	it("the check refuses an enemy, an unchecked unit and any other place", function()
		local ASK = 'Call("UnitPosition", unit)'
		local cases = {
			{ "named outside Compat", GOOD, ADDON .. "Data/RangeBands.lua" },
			{ "named outside Compat", 'f("UnitPosition")', VIGIL .. "UI/GroupRange.lua" },
			{ "named outside Range.Member", GOOD .. 'local p = Resolve("UnitPosition")\n' },
			{ "named outside Range.Member", GOOD .. 'function Unit.Where(unit) return Call("UnitPosition", unit) end\n' },
			{ "Range.Member does not start by", swap('\tif not isMember(unit) then return nil, nil, "no-member" end\n', "") },
			{ "Range.Member does not start by", swap("if not isMember(unit)", "if enemy and not isMember(unit)") },
			{ "Range.Member does not start by", GOOD .. "function Range.Member(unit) return 1 end\n" },
			{ "isMember is not the group's own", swap("^party[1-4]$", "^party") },
			{ "isMember is not the group's own", swap('unit == "raid40"', 'unit == "raid40" or unit == "target"') },
			{ "isMember is not the group's own", GOOD .. "isMember = function() return true end\n" },
			{ "asked about another unit", swap(ASK, 'Call("UnitPosition", "target")') },
			{ "asked about another unit", swap(ASK, 'Call("UnitPosition", "nameplate1")') },
			{ "asked about another unit", swap(ASK, 'Call("UnitPosition", unit .. "target")') },
			{ "asked about another unit", swap(ASK, 'Resolve("UnitPosition")(unit)') },
			{ "the unit is changed", swap("\tlocal ok, x", '\tunit = "target"\n\tlocal ok, x') },
		}
		for i, case in ipairs(cases) do
			local found = table.concat(positionProblems(case[3] or COMPAT, case[2]), "; ")
			truthy(found:find(case[1], 1, true), ("case %d: %s, got: %s"):format(i, case[1], found))
		end
	end)
end)

-- The chat other players read (ADR 0001, ADR 0033 point 7, SPEC-12 §1.7): one door, one caller. `SendChatMessage` is named
-- only by Compat, in the entry chat.Send of Compat.APIS, in Chat.Send and in Chat.IsSend (which only compares a
-- name); Chat.Send refuses every channel but the three before anything else; Compat.Chat is used only by
-- Data/ControlNotice.lua, which calls Chat.Send once, with a text made of its own locale keys. No other way to reach
-- another player (addon messages, whispers, mail, the chat box) is named anywhere. Returns what breaks this in a source.
local CHAT_NAMES = { "SendAddonMessage", "RegisterAddonMessagePrefix", "BNSend", "SendMail", "SendText", "C_Club", "C_GuildInfo",
	"ChatFrame_", "ChatEdit_", "ChatFrameUtil", "ChatThrottleLib", "AceComm", "JoinChannelByName", "JoinTemporaryChannel", "InviteUnit",
	"DoEmote", "PerformEmote", "SendSystemMessage" }
local SEND_GUARD = '^function Chat%.Send%(text, channel%)%s*if IsSecret%(channel%) or type%(channel%) ~= "string" or not '
	.. 'Chat%.CHANNELS%[channel%] then return nil, "channel" end\n'
local function chatProblems(file, source)
	local code, found = codeOnly(source, true), {}
	local function count(text, pattern) return select(2, text:gsub(pattern, "")) end
	for _, name in ipairs(CHAT_NAMES) do
		if code:find(name, 1, true) then found[#found + 1] = "names " .. name end
	end
	if IS_COMPAT[file] then
		local named = count(code, "SendChatMessage")
		if named == 0 then return found end
		local lines = "\n" .. code
		local send = lines:match("\n(function Chat%.Send%(.-\nend)\n") or ""
		local is = lines:match("\n(function Chat%.IsSend%(.-\nend)\n") or ""
		local entries = count(code, '{ "chat%.Send", "C_ChatInfo%.SendChatMessage"')
		if entries + count(send, "SendChatMessage") + count(is, "SendChatMessage") ~= named then
			found[#found + 1] = "SendChatMessage named outside Chat.Send"
		end
		if count(code, "function Chat%.Send%(") ~= 1 or not send:find(SEND_GUARD) then
			found[#found + 1] = "Chat.Send does not start by refusing every other channel"
		end
		if count(send, "pcall%(fn, text, channel%)") ~= 1 or count(send, "[^%w_]fn%(") ~= 0 or count(is, "pcall") ~= 0 then
			found[#found + 1] = "the call is not the one of Chat.Send"
		end
		if count(code, "CHANNELS") ~= 2
			or not code:find("\nChat.CHANNELS = { PARTY = true, RAID = true, SAY = true }", 1, true) then
			found[#found + 1] = "the channels are not the three"
		end
		if not code:find("if text:find(\"[%z\\1-\\31\\127|]\") then return nil, \"unsafe\" end", 1, true) then
			found[#found + 1] = "links and control characters are not refused"
		end
		return found
	end
	if code:find("SendChatMessage", 1, true) then found[#found + 1] = "SendChatMessage named outside Compat" end
	if code:find("C_ChatInfo", 1, true) then found[#found + 1] = "C_ChatInfo named outside Compat" end
	local uses = code:find("[%.:]Chat%f[^%w_]") or code:find("[\"']Chat[\"']")
	if file ~= ADDON .. "Data/ControlNotice.lua" then
		if uses then found[#found + 1] = "Compat.Chat used outside Data/ControlNotice.lua" end
		return found
	end
	if count(code, "Chat%.Send%f[^%w_]") ~= 1 or count(code, "Chat%.Send%(text, channel%)") ~= 1 then
		found[#found + 1] = "not one call of Chat.Send(text, channel)"
	end
	if count(code, "local text = write%(best%.word, best%.health, best%.left%)") ~= 1 then
		found[#found + 1] = "the text is not the one of the specification"
	end
	for key in code:gmatch("[^%w_]L%.([%w_]+)") do
		if not key:find("^CC_SAY") then found[#found + 1] = "the text uses " .. key end
	end
	return found
end

describe("the chat others read (M24.3, SPEC-12 CN-01, ADR 0033)", function()
	local NOTICE = ADDON .. "Data/ControlNotice.lua"

	it("has one door, Compat.Chat.Send, and one caller, Data/ControlNotice.lua, in the whole addon and its modules", function()
		local files = {}
		for _, file in ipairs(addonFiles()) do
			files[file] = true
			if not IS_COMPAT[file] then deepEq(chatProblems(file, Mock.ReadSource(file)), {}, file) end
		end
		deepEq(chatProblems(COMPAT, compatSource()), {}, "Compat, all its files")
		truthy(files[COMPAT] and files[NOTICE])
		truthy(codeOnly(compatSource(), true):find('Resolve("C_ChatInfo.SendChatMessage")', 1, true))
		deepEq(violations("Data/ControlNotice.lua", Mock.ReadSource(NOTICE), gameNames(), false), {})
		local code = codeOnly(Mock.ReadSource(NOTICE), true)
		for _, name in ipairs({ "CreateFrame", "Config:Set", "Bus.Emit", "Scheduler.Start", "print", "LOSS_OF_CONTROL_UPDATE" }) do
			falsy(code:find(name, 1, true), name)
		end
	end)

	it("Compat.Control and the player's health are read by Data/ControlNotice.lua only", function()
		for _, file in ipairs(addonFiles()) do
			if not IS_COMPAT[file] and file ~= NOTICE then
				local code = codeOnly(Mock.ReadSource(file), true)
				for _, name in ipairs({ "Control.Read", "HealthPercent", "C_LossOfControl" }) do
					falsy(code:find(name, 1, true), file .. " names " .. name)
				end
			end
		end
	end)

	it("the check finds every other way to reach the chat", function()
		local compat, notice = compatSource(), Mock.ReadSource(NOTICE)
		local function swap(source, from, to)
			local at, till = source:find(from, 1, true)
			truthy(at, "the source has " .. from)
			return source:sub(1, at - 1) .. to .. source:sub(till + 1)
		end
		local GUARD = '\tif IsSecret(channel) or type(channel) ~= "string" or not Chat.CHANNELS[channel] then return nil, "channel" end\n'
		local VIEW, ALERTS = ADDON .. "UI/Window.lua", ADDON .. "Data/Alerts.lua"
		local cases = {
			{ ALERTS, 'SendChatMessage("x")', "outside Compat" },
			{ VIEW, 'C_ChatInfo.SendChatMessage("x", "SAY")', "outside Compat" },
			{ ALERTS, 'Compat.Resolve("C_ChatInfo.SendChatMessage")("x")', "outside Compat" },
			{ ALERTS, 'Compat.Call("C_ChatInfo." .. name, "x")', "C_ChatInfo named" },
			{ ALERTS, 'ns.Compat.Chat.Send("x", "PARTY")', "outside Data/ControlNotice.lua" },
			{ VIGIL .. "UI/Vigil.lua", "local Chat = ns.Compat.Chat", "outside Data/ControlNotice.lua" },
			{ ALERTS, 'ns.Compat["Chat"].Send("x", "PARTY")', "outside Data/ControlNotice.lua" },
			{ ALERTS, 'C_ChatInfo.SendAddonMessage("a", "b")', "names SendAddonMessage" },
			{ COMPAT, compat .. '\nfunction Compat.Say(t) return Call("C_ChatInfo.SendAddonMessage", t) end\n', "names SendAddonMessage" },
			{ COMPAT, compat .. '\nfunction Compat.Say(t) return Call("C_ChatInfo.SendChatMessage", t) end\n', "outside Chat.Send" },
			{ COMPAT, compat .. "\nfunction Chat.Send(text, channel) return true end\n", "does not start by" },
			{ COMPAT, swap(compat, GUARD, ""), "does not start by" },
			{ COMPAT, swap(compat, "not Chat.CHANNELS[channel] then", "channel == nil then"), "does not start by" },
			{ COMPAT, swap(compat, "SAY = true }", "SAY = true, YELL = true }"), "not the three" },
			{ COMPAT, compat .. "\nChat.CHANNELS.GUILD = true\n", "not the three" },
			{ COMPAT, swap(compat, "pcall(fn, text, channel)", 'pcall(fn, text, "YELL")'), "the call is not" },
			{ COMPAT, swap(compat, '\tif text:find("[%z\\1-\\31\\127|]") then return nil, "unsafe" end\n', ""), "links and control" },
			{ NOTICE, notice .. '\nChat.Send("x", "PARTY")\n', "not one call" },
			{ NOTICE, notice .. "\nlocal send = Chat.Send\n", "not one call" },
			{ NOTICE, swap(notice, "local text = write(best.word, best.health, best.left)", "local text = ns.L.ALERT"), "the text is not" },
			{ NOTICE, notice .. "\nlocal x = L.ALERT_AGGRO\n", "the text uses ALERT_AGGRO" },
		}
		for i, case in ipairs(cases) do
			local problems = table.concat(chatProblems(case[1], case[2]), "; ")
			truthy(problems:find(case[3], 1, true), ("case %d: %s, got: %s"):format(i, case[3], problems))
		end
		deepEq(chatProblems(ALERTS, "-- SendChatMessage and Compat.Chat.Send in a comment\nlocal t = ns.ChatLog"), {})
	end)
end)

describe("the distance bands (M21.3, SPEC-11 RB-01, RB-02, RB-08; ADR 0031)", function()
	it("the item and interaction questions are named only by Compat, Compat.Range only by Data/RangeBands.lua",
		function()
		for _, file in ipairs(addonFiles()) do
			local code = codeOnly(Mock.ReadSource(file), true)
			if not IS_COMPAT[file] then
				for _, name in ipairs({ "CheckInteractDistance", "IsItemInRange", "IsSpellInRange", "C_Item", "UnitRace" }) do
					falsy(code:find(name, 1, true), file .. " names " .. name)
				end
				if file ~= ADDON .. "Data/RangeBands.lua" then falsy(code:find("Compat.Range", 1, true), file) end
			end
		end
		local compat = codeOnly(compatSource(), true)
		falsy(compat:find('"IsItemInRange"', 1, true), "the global is not in the dump")
		falsy(compat:find("_G.IsItemInRange", 1, true))
		local _, calls = compat:gsub('rangeFlag%("CheckInteractDistance"', "")
		eq(calls, 1, "one place asks it, behind the combat check")
	end)

	it("the check reads strings but not comments", function()
		eq(codeOnly('a("UnitPosition") -- GetUnitSpeed', true):find("GetUnitSpeed", 1, true), nil)
		truthy(codeOnly('a("UnitPosition")', true):find("UnitPosition", 1, true))
		truthy(codeOnly("a([[UnitPosition]])", true):find("UnitPosition", 1, true))
		falsy(codeOnly('a("UnitPosition")'):find("UnitPosition", 1, true))
	end)

	it("Data/RangeBands.lua is loaded, names no game API, makes no frame, saves nothing and reads no name", function()
		local files = {}
		for _, file in ipairs(addonFiles()) do files[file] = true end
		truthy(files[ADDON .. "Data/RangeBands.lua"])
		local source = Mock.ReadSource(ADDON .. "Data/RangeBands.lua")
		deepEq(violations("Data/RangeBands.lua", source, gameNames(), false), {})
		local code = codeOnly(source, true)
		for _, name in ipairs({ "CreateFrame", "OnUpdate", "SetScript", "Unit.Name", "Unit.GUID", "Spell.Name", "Config",
			"SavedVariables", "Scheduler" }) do
			falsy(code:find(name, 1, true), name)
		end
		truthy(source:find("LibRangeCheck-3.0", 1, true) and source:find("MIT", 1, true), "the source of the numbers")
	end)
end)

describe("the click on a row (M21.8, SPEC-11 CK-02, CK-03, CK-08)", function()
	it("protected frames are named only by Compat, used only by UI/VigilTarget.lua, and nothing targets by itself",
		function()
		for _, file in ipairs(addonFiles()) do
			local code = codeOnly(Mock.ReadSource(file), true)
			if not IS_COMPAT[file] then
				for _, name in ipairs({ "SecureActionButton", "StateDriver", "SetAttribute", "macrotext", "/target" }) do
					falsy(code:find(name, 1, true), file .. " names " .. name)
				end
				if file ~= VIGIL .. "UI/VigilTarget.lua" then falsy(code:find("Compat.Secure", 1, true), file) end
			end
			for _, name in ipairs({ "TargetUnit", "RunMacroText", "SecureActionButton_OnClick", "ClearTarget", "AssistUnit" }) do
				falsy(code:find(name, 1, true), file .. " names " .. name)
			end
		end
		local view = codeOnly(Mock.ReadSource(VIGIL .. "UI/VigilTarget.lua"))
		for _, name in ipairs({ "SetPoint", "SetParent", "CreateFrame", ":Show()", ":Hide()", "SetSize", "Click" }) do
			falsy(view:find(name, 1, true), "UI/VigilTarget.lua calls " .. name)
		end
	end)
end)

describe("the hint behind the camera (M22.3, SPEC-11 DR-01)", function()

	-- The rule: the question about the camera, its interface and its event are named by Compat only.
	local function camera(file, source)
		if IS_COMPAT[file] then return nil end
		local code = codeOnly(source, true)
		for _, name in ipairs({ "IsNamePlateUnitBehindCamera", "C_NamePlateManager", "BEHIND_CAMERA" }) do
			if code:find(name, 1, true) then return name end
		end
		return nil
	end

	it("only Compat asks whether a plate is behind the camera, and no file listens for its event", function()
		for _, file in ipairs(addonFiles()) do isNil(camera(file, Mock.ReadSource(file)), file) end
		local compat = codeOnly(compatSource(), true)
		truthy(compat:find("C_NamePlateManager.IsNamePlateUnitBehindCamera", 1, true))
		falsy(compat:find("BEHIND_CAMERA", 1, true))
	end)

	it("the rule refuses a broken sample anywhere else", function()
		for _, sample in ipairs({ "local b = C_NamePlateManager.IsNamePlateUnitBehindCamera(unit)",
			'local fn = Resolve("C_NamePlateManager.IsNamePlateUnitBehindCamera")',
			'self:RegisterEvent("NAME_PLATE_UNIT_BEHIND_CAMERA_CHANGED", fn)',
			"local ask = _G.C_NamePlateManager" }) do
			for _, file in ipairs({ ADDON .. "Data/Direction.lua", ADDON .. "Data/PreAggro.lua",
				ADDON .. "Data/CastWatch.lua", VIGIL .. "UI/BehindHint.lua", MODULE .. "UI/Plates.lua" }) do
				truthy(camera(file, sample), file .. ": " .. sample)
			end
		end
		isNil(camera(ADDON .. "Data/Direction.lua", "-- C_NamePlateManager.IsNamePlateUnitBehindCamera in a comment"))
	end)

	it("Compat's question is asked by Data/Direction.lua only; the hint measures nothing and asks no position",
		function()
		for _, file in ipairs(addonFiles()) do
			if not IS_COMPAT[file] and file ~= ADDON .. "Data/Direction.lua" then
				falsy(codeOnly(Mock.ReadSource(file), true):find("BehindCamera(", 1, true), file)
			end
		end
		local files = {}
		for _, file in ipairs(addonFiles()) do files[file] = true end
		local data, view = ADDON .. "Data/Direction.lua", VIGIL .. "UI/BehindHint.lua"
		truthy(files[data] and files[view])
		deepEq(violations("Data/Direction.lua", Mock.ReadSource(data), gameNames(), false), {})
		for _, file in ipairs({ data, view }) do
			local code = codeOnly(Mock.ReadSource(file), true)
			for _, name in ipairs({ "GetCenter", "GetLeft", "GetRight", "GetTop", "GetBottom", "GetRect", "GetScaledRect",
				"Intersects", "IsMouseOver", "IsAnchoringRestricted", "SetRotation", "GetPlayerFacing", "GetNamePlate",
				"FrameFor", "Compat.Range", "SetCVar", "NAME_PLATE_", "Unit.Name", "Unit.GUID", "OnUpdate",
				"CreateAnimationGroup", "SavedVariables" }) do
				falsy(code:find(name, 1, true), file .. " names " .. name)
			end
		end
		falsy(codeOnly(Mock.ReadSource(data)):find("CreateFrame", 1, true))
	end)
end)

describe("the proximity (M21.4, SPEC-11 PX-01, RB-02, VW-04; ADR 0031)", function()
	it("Data/Proximity.lua is loaded, names no game API, makes no frame, saves nothing and reads no name", function()
		local files = {}
		for _, file in ipairs(addonFiles()) do files[file] = true end
		truthy(files[ADDON .. "Data/Proximity.lua"])
		local source = Mock.ReadSource(ADDON .. "Data/Proximity.lua")
		deepEq(violations("Data/Proximity.lua", source, gameNames(), false), {})
		local code = codeOnly(source, true)
		for _, name in ipairs({ "CreateFrame", "OnUpdate\"", "SetScript", "Unit.Name", "Unit.GUID", "SavedVariables", "Config:Set",
			"Compat.Range", "SetCVar", "NAME_PLATE_", "table.sort(rows", "ns.L" }) do
			falsy(code:find(name, 1, true), name)
		end
		for _, word in ipairs({ '"safe"', '"clear"', '"danger"' }) do falsy(code:lower():find(word, 1, true), word) end
	end)

	it("the strict questions of the registry's tokens are asked only by the two counts", function()
		local users = { ["Core/Compat/Units.lua"] = true, ["Data/PreAggro.lua"] = true, ["Data/Proximity.lua"] = true }
		for _, file in ipairs(addonFiles()) do
			if not users[file:sub(#ADDON + 1)] then falsy(codeOnly(Mock.ReadSource(file)):find("CountUnit", 1, true), file) end
		end
	end)
end)

-- The pool alert (M24.5, SPEC-12 §2; ADR 0003): a hypothesis from the kind and the school of a hit. The amount is secret
-- and is never named; the only game event of hits is heard by Data/PoolWatch.lua, through Compat.UnitEvent.
describe("the pool alert (M24.5, SPEC-12 §2.3)", function()
	local POOL = ADDON .. "Data/PoolWatch.lua"

	it("Data/PoolWatch.lua is loaded, names no game API, makes no frame and reads no name", function()
		local files = {}
		for _, file in ipairs(addonFiles()) do files[file] = true end
		truthy(files[POOL])
		local source = Mock.ReadSource(POOL)
		deepEq(violations("Data/PoolWatch.lua", source, gameNames(), false), {})
		local code = codeOnly(source)
		for _, name in ipairs({ "CreateFrame", "OnUpdate", "SetScript", "UnitName", "UnitGUID", "COMBAT_LOG", "C_UnitAuras",
			"C_Spell", "spellID", "SavedVariables", "Config:Set", "ALERT_RAISED", "STATE_CHANGED", "PlaySound", "Compat.Chat",
			"FlashClientIcon", "DANGER" }) do
			falsy(code:find(name, 1, true), name)
		end
	end)

	it("never names the amount: it comes into the listener and goes nowhere", function()
		local code = codeOnly(Mock.ReadSource(POOL), true)
		falsy(code:lower():find("amount", 1, true))
		truthy(code:find("local function onCombat(unit, kind, _, _, schoolMask)", 1, true))
		truthy(code:find("PoolWatch.Hit(kind, schoolMask, Compat.Now())", 1, true), "only the kind and the school go on")
	end)

	it("is the only one that hears the hits of the player", function()
		for _, file in ipairs(addonFiles()) do
			if file ~= POOL then
				falsy(codeOnly(Mock.ReadSource(file), true):find("UNIT_COMBAT", 1, true), file .. " names UNIT_COMBAT")
			end
		end
	end)
end)

describe("the What's new popup (M25.3, SPEC-13 §6.2, WN-05)", function()
	local WHATS_NEW = ADDON .. "Data/WhatsNew.lua"

	it("Data/WhatsNew.lua and the folder on demand are scanned and name no game API; only the window's file makes frames", function()
		local files = {}
		for _, file in ipairs(addonFiles()) do files[file] = true end
		local WINDOW = NEWS .. "UI/News.lua"   -- M25.5: the one file of the folder that draws, as the files of UI/ do
		for _, file in ipairs({ WHATS_NEW, NEWS .. "Module.lua", NEWS .. "Data/Offer.lua", WINDOW }) do
			truthy(files[file], file)
			local source = Mock.ReadSource(file)
			deepEq(violations(file, source, gameNames(), file == WINDOW), {})
			local code = codeOnly(source, true)
			for _, name in ipairs({ "RegisterEvent", "UnitName", "UnitGUID", "SendChatMessage", "SetPropagateKeyboardInput" }) do
				falsy(code:find(name, 1, true), file .. " names " .. name)
			end
			if file ~= WINDOW then
				for _, name in ipairs({ "CreateFrame", "SetScript", "Bus.On" }) do
					falsy(code:find(name, 1, true), file .. " names " .. name)
				end
			end
		end
	end)

	it("only Compat names the functions of the addon list, the films and the game's windows", function()
		for _, file in ipairs(addonFiles()) do
			if not IS_COMPAT[file] then
				local code = codeOnly(Mock.ReadSource(file), true):gsub("%(GetUIPanel%)\"", "")   -- the words of /atw debug
				for _, name in ipairs({ "C_AddOns", "InCinematic", "GetUIPanel", "WorldMapFrame", "GameMenuFrame" }) do
					falsy(code:find(name, 1, true), file .. " names " .. name)
				end
			end
		end
	end)
end)
