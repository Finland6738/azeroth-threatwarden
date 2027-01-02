-- Adapted from Azeroth Accord (Tests/lib/harness.lua), same owner, GPL-3.0 (ADR 0012).
-- The Lua side of the offline test harness (ADR 0010). Tests/run_tests.py loads this chunk with a config table and
-- calls H.countTests(i) and H.runFile(i).
--
-- Two Lua "worlds" live in one Lua 5.1 state (lupa.lua51):
--   * the harness (this file, the assertion library, the test files' own helpers) runs in the real globals;
--   * the "game" (mock client, the libraries, the addon) runs in the table E, its global environment, via setfenv.
-- The mock client is the one of azeroth-kit (Libs/AzerothKit/Mock, fetched and never edited here, ADR 0044) with the
-- domains of this addon on top (Tests/mock/*.lua, M28.3).
-- Booting empties E in place and fills it again, so a test that holds `_G` or `Mock` keeps a valid reference, while a
-- value copied out of the game before a reload goes stale, as it would after a real /reload.
--
-- Boot order, as the client does it: the mock client (the kit's, then Tests/mock), the setups of the test, the libraries and the addon files in TOC
-- order (each called with the addon name and one private table, Mock.ns), the SavedVariables, ADDON_LOADED,
-- PLAYER_LOGIN, PLAYER_ENTERING_WORLD.
--
-- What a setup (before_boot, T.boot) can do besides configuring the mock client:
--   Mock.saved = { AzerothThreatwardenDB = { ... } }   the saved data "on disk" before the first login
--   Mock.features = { monitor = true }                 feature switches turned on for this test (ADR 0014)
--   Mock.before21 = true                              the switches of M20 and M21 off unless a setup turns one on
--   Mock.before23 = true                              the switches of M23 and M24 off unless a setup turns one on
--   Mock.shipped = true                               `plates`, `platethreat`, `classadvice`, `tactics` and `callicons` as shipped (else off, see below)
--   Mock.reports = true                               the folder of the reports loaded after the login, as when the
--                                                     player opened one (M27.2, ADR 0043); else the test opens it
--   Mock.OnFilesLoaded(function() ... end)             runs after the addon files, before ADDON_LOADED
--   Mock.addons = { AzerothThreatwarden_Plateswarden = false }   a module unticked in the AddOns list (ADR 0026); the same
--                                                                for AzerothThreatwarden_Vigilwarden (ADR 0031)
-- The modules (cfg.modules) load after the core's ADDON_LOADED, each with its own name and private table; one with
-- ## LoadOnDemand waits for C_AddOns.LoadAddOn (H.loadModule; Tests/mock/41_addons.lua says what a test can change).
local cfg = ...

local H = {
	addonName = cfg.addonName,
	tocFields = cfg.tocFields,
	savedVars = cfg.savedVars,
	modules = cfg.modules or {},   -- { name, onDemand, tocFields, plan }, in the order they load
	validEvents = cfg.events,
	traceback = debug.traceback,
	os = os,
	realWidths = cfg.realWidths == true,
	-- the bytes of a file of the repository ("AzerothThreatwarden/Media/Fonts/Outfit-Medium.ttf"), nil when it is not there
	readFile = function(path)
		local ok, data = pcall(cfg.readfile, cfg.root .. "/" .. path)
		if ok then return data end
		return nil
	end,
}

local E, Mock = {}, {}
H.E, H.Mock = E, Mock
H.debug, H.type, H.tostring, H.rawequal, H.randomseed = debug, type, tostring, rawequal, math.randomseed

local T = assert(loadstring(cfg.readfile(cfg.assertPath), "@Tests/lib/assert.lua"))()

-- The plain Lua names the test files see while no client is built (testEnv, below).
local STD_GLOBALS = {
	"assert", "error", "ipairs", "pairs", "next", "pcall", "xpcall", "select", "tonumber", "tostring", "type", "unpack",
	"rawget", "rawset", "rawequal", "setmetatable", "getmetatable", "getfenv", "setfenv", "collectgarbage", "newproxy",
}

-- The count of the Lua VM instructions, for T.instructions and for the work clock (Mock.WorkClock, Tests/mock/00_kit.lua).
-- Lua 5.1 hooks one thread at a time, so every coroutine of the game gets the hook in use when it is made, and the wrapper
-- that does it is there before the libraries load: one that keeps coroutine.create and resume for itself
-- (AzerothLib-Jobs-1.0) would otherwise run uncounted.
--
-- The mock client is not counted (M28.3): in the game a method of a widget or a function of the client is C code and
-- runs no Lua instruction, so a budget speaks of the addon and its libraries whatever the mock client costs. A block of
-- instructions that ends in a file of Mock/ (the kit's) or of Tests/mock/ is left out. Each hook sets itself again as it
-- ends, for 3 instructions less than a block (its return is one more): a block holds 96 instructions of 100, as it
-- did when the hook's own four were in it, so a count means what it meant. A block of 1 to 3 is not set again: one
-- instruction at a time is counted exactly, and a count under 1 would take the hook away.
local CLOCK_STEP = 100                                 -- the grain of the work clock: 1/2000 ms
local work = 0                                         -- instructions counted before the count that runs
local measured, measureStep = 0, 0                     -- the blocks of the T.instructions that runs, and their size
local threads = setmetatable({}, { __mode = "k" })     -- the game's coroutines
local hookNow, stepNow                                 -- the hook every thread has now (nil: none)

local getinfo, sethook = debug.getinfo, debug.sethook
-- getinfo gives a new table at each call: what the hooks make is kept apart, and the collectgarbage of the game and of the
-- tests (H.boot) does not count it. A measure of bytes collects, stops the collector and reads the count twice.
local gc = collectgarbage
local hookKB = 0                                       -- made by the hooks since the last full collection
local function countOfGame(option, argument)
	if option == "count" then return gc("count") - hookKB end
	if option == nil or option == "collect" then hookKB = 0 end
	return gc(option, argument)
end
local ofMock = setmetatable({}, { __index = function(t, source)
	local mock = (source:find("Mock/", 1, true) or source:find("Tests/mock/", 1, true)) ~= nil
	t[source] = mock
	return mock
end })

local function clockHook()
	local before = gc("count")
	local mock = ofMock[getinfo(2, "S").source]
	hookKB = hookKB + gc("count") - before
	if not mock then work = work + CLOCK_STEP end
	sethook(clockHook, "", CLOCK_STEP - 3)
end

local function measureHook()
	local before = gc("count")
	local mock = ofMock[getinfo(2, "S").source]
	hookKB = hookKB + gc("count") - before
	if not mock then measured = measured + 1 end
	if measureStep > 3 then sethook(measureHook, "", measureStep - 3) end   -- a count under 1 takes the hook away
end

-- The thread that runs is set last and unset first, so that the arming itself is not counted.
local function arm(hook, step)
	hookNow, stepNow = hook, step
	debug.sethook()
	for thread in pairs(threads) do
		if hook then debug.sethook(thread, hook, "", step) else debug.sethook(thread) end
	end
	if hook then debug.sethook(hook, "", step) end
end

function H.work() return work + measured * measureStep end
function H.countWork() if not hookNow then arm(clockHook, CLOCK_STEP) end end

local function copyTable(t)
	local c = {}
	for k, v in pairs(t) do c[k] = v end
	return c
end

local function readSource(path)
	local source = cfg.readfile(path)
	if source:sub(1, 3) == "\239\187\191" then source = source:sub(4) end   -- a UTF-8 byte order mark
	return source
end

local function loadChunk(path, display, env)
	local chunk, err = loadstring(readSource(path), "@" .. display)
	if not chunk then error(err, 0) end
	setfenv(chunk, env or E)
	return chunk
end

-- The builder of the kit's mock client: buildKit(Mock, E) empties both tables and fills them. It gives the game copies of
-- the plain Lua library as it was before the first client (the kit changes the methods of strings, for the whole state).
local function plainLibrary()
	local plain = copyTable(_G)
	for _, name in ipairs({ "string", "table", "math", "coroutine", "os", "debug" }) do plain[name] = copyTable(_G[name]) end
	plain._G = _G
	return plain
end
local kitHost = { lua = plainLibrary(), prefix = "" }
function kitHost.read(path) return readSource(cfg.root .. "/" .. path) end
function kitHost.readMock(name) return readSource(cfg.kitMock .. "/" .. name) end
function kitHost.list() error("Mock.List is not used in this repository", 2) end
local buildKit = assert(loadstring(kitHost.readMock("client.lua"), "@Libs/AzerothKit/Mock/client.lua"))(kitHost)

-- SavedVariables as the client writes them: a table literal per variable. Functions and userdata cannot be saved (the
-- client drops them silently; the harness fails, because it is always a bug in the addon, and a secret value of the mock
-- is userdata: saving one fails the test, SPEC-01 ARC-11).
local function serialize(value, path, seen)
	local t = type(value)
	if t == "number" then
		if value ~= value or value == math.huge or value == -math.huge then
			error("SavedVariables: " .. path .. " is not a finite number", 0)
		end
		return string.format("%.17g", value)
	elseif t == "string" then
		return string.format("%q", value)
	elseif t == "boolean" then
		return tostring(value)
	elseif t == "table" then
		seen = seen or {}
		if seen[value] then error("SavedVariables: " .. path .. " is a circular table", 0) end
		seen[value] = true
		local keys = {}
		for k in pairs(value) do
			local kt = type(k)
			if kt ~= "string" and kt ~= "number" and kt ~= "boolean" then
				error("SavedVariables: " .. path .. " has a key of type " .. kt
					.. (kt == "userdata" and " (a secret value?)" or ""), 0)
			end
			keys[#keys + 1] = k
		end
		table.sort(keys, function(a, b)
			local ta, tb = type(a), type(b)
			if ta ~= tb then return ta < tb end
			if ta == "number" or ta == "string" then return a < b end
			return tostring(a) < tostring(b)
		end)
		local parts = {}
		for _, k in ipairs(keys) do
			parts[#parts + 1] = "[" .. serialize(k, path .. ".<key>", seen) .. "]="
				.. serialize(value[k], path .. "." .. tostring(k), seen)
		end
		seen[value] = nil
		return "{" .. table.concat(parts, ",") .. "}"
	end
	error("SavedVariables: " .. path .. " is a " .. t .. ", which cannot be saved"
		.. (t == "userdata" and " (a secret value?)" or ""), 0)
end
H.serialize = serialize

local function deserialize(text)
	local chunk = assert(loadstring("return " .. text, "=SavedVariables"))
	setfenv(chunk, {})
	return chunk()
end

local function isLibrary(name)
	return name:find("^" .. cfg.addonName .. "/Libs/") ~= nil or name:find("^" .. cfg.addonName .. "/embeds%.xml") ~= nil
end

-- The bucket array of Lua 5.1's string table in KB (8 bytes a bucket). It doubles when the strings outnumber its
-- buckets and halves at a collection when they are fewer than a quarter, so it moves in steps of 32 to 256 KB wherever
-- the string count of the whole state crosses a power of two: the API dump's 1 700 event names (cfg.events, only where
-- the dump is found) or the test files that ran before move those steps, not what a test measures. Found by making new
-- strings with the collector stopped until the array doubles: the jump of the count is the old array plus one string.
-- The strings are garbage at the next collection; the array stays doubled until a collection halves it again.
local function stringBucketsKB()
	collectgarbage("stop")
	local last, jump = collectgarbage("count") * 1024, nil
	for i = 1, 1e7 do
		local _ = "\1" .. i          -- two new short strings, about 70 bytes; a doubling adds 256 bytes or more
		local now = collectgarbage("count") * 1024
		if now - last > 200 then
			jump = now - last
			break
		end
		last = now
	end
	collectgarbage("restart")
	assert(jump, "the string table never doubled")
	return 2 ^ math.floor(math.log(jump / 8) / math.log(2) + 1e-9) * 8 / 1024
end

-- The size of the Lua state in KB after full collections, until it stops shrinking (Lua 5.1 halves its string table and
-- its buffer only once per collection), without the bucket array of the string table (above): the same objects give
-- the same number whatever else the state holds, on every machine and in every order of the tests.
function H.memoryKB()
	local before, now = math.huge, nil
	for _ = 1, 20 do
		collectgarbage("collect")
		now = collectgarbage("count")
		if before - now < 1 then break end
		before = now
	end
	return now - stringBucketsKB()
end

-- Builds a fresh client and loads the addon.
--   opts.carry     keep Mock.world (clock, player, units, threat, saved text, errors): true on /reload and re-login
--   opts.setups    functions called with Mock after the mock client is built, before the addon loads
--   opts.saved     { VariableName = "table literal" } restored before ADDON_LOADED
--   opts.isReload  second argument of PLAYER_ENTERING_WORLD
-- The switches turned on in v0.21.0 (SPEC-09 Q151), for Mock.before21.
local BEFORE_021 = { "coachpet", "vigilwarden", "explain", "cursorthreat", "alertflash", "rangebands", "proximity",
	"restguard", "clicktarget" }
-- The switches turned on in v0.23.0, for Mock.before23.
local BEFORE_023 = { "ccannounce", "poolalert", "featuretoggles" }

function H.boot(opts)
	opts = opts or {}
	local world = opts.carry and Mock.world or {}

	buildKit(Mock, E)   -- empties both first: who holds `_G` or `Mock` keeps a good reference
	E.collectgarbage = countOfGame
	Mock.world = world

	if hookNow ~= measureHook then arm(nil) end
	for thread in pairs(threads) do threads[thread] = nil end
	local create = E.coroutine.create
	E.coroutine.create = function(fn)
		local thread = create(fn)
		threads[thread] = true
		if hookNow then debug.sethook(thread, hookNow, "", stepNow) end
		return thread
	end
	E.loadstring = function(source, name)
		local chunk, err = loadstring(source, name)
		if chunk then setfenv(chunk, E) end
		return chunk, err
	end

	for _, file in ipairs(cfg.mockFiles) do
		loadChunk(file.path, file.name)(Mock, H)
	end
	Mock.Reload = H.reload
	Mock.Relog = H.relog
	Mock.player.loggedIn = false

	local ns = {}
	Mock.ns = ns   -- the addon's private table, shared by all its files
	local filesLoaded = {}
	function Mock.OnFilesLoaded(fn) filesLoaded[#filesLoaded + 1] = fn end

	for _, setup in ipairs(opts.setups or {}) do setup(Mock) end
	-- the client's own fonts follow its language, which a setup may have changed (Tests/mock/20_widgets.lua)
	if Mock.ApplyClientFonts then Mock.ApplyClientFonts() end
	-- Mock.world.measureMemory (a setup): the Lua state in KB before the files of the addon and its libraries load, and
	-- after the login (Mock.memory, through /reload too).
	-- Never on the first client of a Lua state: the harness's own lists of a client (the paths of the loaded files, the
	-- globals before the addon) live until the next client loads its modules (H.loadModule holds them), so from the second client on
	-- they weigh on both measures, while the first would count them, about 20 KB, as the addon's. So the same boot
	-- runs once before, uncounted, and the number is the same whatever ran before this test.
	if Mock.world.measureMemory and not H.booted then
		H.booted = true
		H.boot(opts)
		return H.boot(opts)
	end
	if Mock.world.measureMemory then Mock.memory = { before = H.memoryKB() } end

	Mock.loadedFiles = {}
	local sourcePaths = {}
	-- The text of a file of the addon as it was loaded ("AzerothThreatwarden/Core/Init.lua"), for the source audits
	-- (locale keys, API boundary); nil for a name that was not loaded.
	function Mock.ReadSource(name)
		local path = sourcePaths[name]
		if not path then return nil end
		return readSource(path)
	end

	-- The global names that exist before the addon's own files run: what appears afterwards is the addon's (ARC-04).
	local before
	local function snapshot()
		before = {}
		for k in pairs(E) do before[k] = true end
	end
	function Mock.NewGlobals()
		local names = {}
		for k in pairs(E) do
			if not before[k] then names[#names + 1] = tostring(k) end
		end
		table.sort(names)
		return names
	end

	-- The files of one addon in TOC order, each called with its name and its private table (as the client does). `guarded`: an
	-- error of a file goes to the client's error handler and the next files load all the same (an addon loaded while playing).
	local function loadFiles(plan, name, private, guarded)
		for _, entry in ipairs(plan) do
			if not before and not isLibrary(entry.name) then snapshot() end
			Mock.loadedFiles[#Mock.loadedFiles + 1] = entry.name
			if entry.path then sourcePaths[entry.name] = entry.path end
			if entry.code then
				local chunk, err = loadstring(entry.code, "@" .. entry.name)
				if not chunk then error(err, 0) end
				setfenv(chunk, E)
				chunk(name, private)
			elseif guarded then
				Mock.safecall(loadChunk(entry.path, entry.name), name, private)
			else
				loadChunk(entry.path, entry.name)(name, private)
			end
		end
		H.loadedAddons[name] = true
	end

	-- Runs every file of Locales/ again: after the login only English and the active language are built (SPEC-08
	-- LOC-11), and a file registered again is built whole at once. The active language does not change.
	function Mock.ReloadLocales()
		for _, entry in ipairs(cfg.plan) do
			if entry.name:find("/Locales/[%a]+%.lua$") then
				local chunk
				if entry.code then
					local err
					chunk, err = loadstring(entry.code, "@" .. entry.name)
					if not chunk then error(err, 0) end
					setfenv(chunk, E)
				else
					chunk = loadChunk(entry.path, entry.name)
				end
				chunk(cfg.addonName, ns)
			end
		end
		-- then the texts of the reports, which join them (Locale.Add, ADR 0043), whether their folder is loaded or not
		for _, module in ipairs(H.modules) do
			for _, entry in ipairs(module.name == cfg.addonName .. "_Reports" and module.plan or {}) do
				if entry.name:find("/Locales/", 1, true) then loadChunk(entry.path, entry.name)(module.name, { ns = ns }) end
			end
		end
	end
	-- Once per boot: every language whole, for the tests that read them all.
	function Mock.WholeLocales()
		if Mock.localesWhole then return end
		Mock.localesWhole = true
		Mock.ReloadLocales()
	end

	H.loadedAddons = {}
	loadFiles(cfg.plan, cfg.addonName, ns)
	if not before then snapshot() end

	-- Feature switches (Core/Features.lua): a setup writes Mock.features = { monitor = true }, and it holds from before
	-- ADDON_LOADED, through /reload too (Mock.world keeps it).
	if Mock.features then Mock.world.features = Mock.features end
	-- `plates` and `platethreat` are on in the shipped code since v0.15.0 and `classadvice` since v0.16.0 (`tactics` since v0.17.0, `callicons` since v0.18.0); the suite starts
	-- with them off, so that a test of another part does not also run the nameplates or the spell book. A test of those
	-- turns them on; Mock.shipped keeps them. Likewise `timetopull`, `preaggro` and `coachflee`, on since v1.0.0 (owner's decision of
	-- 2026-12-22, SPEC-09 Q31): every test written while they were off keeps the addon it was written for.
	if Mock.shipped then Mock.world.shipped = true end
	-- A test file written while the parts of M20 and M21 were off (they are on since v0.21.0) sets Mock.before21: they
	-- are off there unless a setup asks for one.
	if Mock.before21 then Mock.world.before21 = true end
	-- Likewise Mock.before23 for the files written while the switches of M23 and M24 were off (on since v0.23.0).
	if Mock.before23 ~= nil then Mock.world.before23 = Mock.before23 end
	if ns.Features then
		if not Mock.world.shipped then ns.Features.plates, ns.Features.platethreat, ns.Features.classadvice, ns.Features.tactics, ns.Features.callicons = false, false, false, false, false end
		if not Mock.world.shipped then ns.Features.timetopull, ns.Features.preaggro, ns.Features.coachflee = false, false, false end
		for name, on in pairs(Mock.world.features or {}) do ns.Features[name] = on end
		if Mock.world.before23 and not Mock.world.shipped then
			for _, name in ipairs(BEFORE_023) do
				if (Mock.world.features or {})[name] == nil then ns.Features[name] = false end
			end
		end
		if Mock.world.before21 and not Mock.world.shipped then
			for _, name in ipairs(BEFORE_021) do
				if (Mock.world.features or {})[name] == nil then ns.Features[name] = false end
			end
		end
	end

	for _, fn in ipairs(filesLoaded) do fn() end

	-- The saved data on disk: the text of the last logout, or what a setup put in Mock.saved (copied through the same
	-- serializer, so the addon never holds the test's own tables).
	local saved = opts.saved
	if not saved and Mock.saved then
		saved = {}
		for name, value in pairs(Mock.saved) do saved[name] = serialize(value, name) end
	end
	for name, text in pairs(saved or {}) do E[name] = deserialize(text) end

	Mock.Fire("ADDON_LOADED", cfg.addonName, false)
	-- The modules (ADR 0026), after the core's ADDON_LOADED as the client loads a dependent addon: each with its own
	-- private table (Mock.moduleNs[name]), unless a setup left it out (Mock.addons = { [name] = false }, kept through
	-- /reload like the switches: unticked in the AddOns list).
	if Mock.addons then Mock.world.addons = Mock.addons end
	Mock.moduleNs = {}
	function H.loadModule(module, guarded)
		local private = {}
		Mock.moduleNs[module.name] = private
		loadFiles(module.plan, module.name, private, guarded)
		Mock.Fire("ADDON_LOADED", module.name, false)
	end
	for _, module in ipairs(H.modules) do
		if not module.onDemand and not (Mock.world.addons and Mock.world.addons[module.name] == false) then H.loadModule(module) end
	end
	Mock.player.loggedIn = true
	Mock.Fire("PLAYER_LOGIN")
	Mock.Fire("PLAYER_ENTERING_WORLD", not opts.isReload, opts.isReload == true)
	if Mock.memory then Mock.memory.loaded = H.memoryKB() end
	if Mock.reports then Mock.world.reports = true end   -- kept through /reload, like the switches
	if Mock.world.reports then ns.ReportsDoor.Load() end   -- after the measure: the login does not load them (ADR 0043)
	H.booted = true
end

-- Logout: PLAYER_LOGOUT, then the SavedVariables the TOC declares, as the client would write them. Mock.savedText keeps
-- the text "written to disk". H.boot({ carry = true, saved = <that table> }) logs in again.
function H.logout()
	Mock.Fire("PLAYER_LOGOUT")
	local saved = {}
	for _, name in ipairs(cfg.savedVars) do
		local value = E[name]
		if value ~= nil then saved[name] = serialize(value, name) end
	end
	Mock.world.savedText = saved
	Mock.world.now = Mock.Now() / 1e6   -- the clock of the next client goes on from here (Tests/mock/00_kit.lua)
	return saved
end

-- /reload: logout, the Lua state rebuilt, the SavedVariables read back; the world (time, player, units, combat, threat)
-- is untouched, so a reload in the middle of a fight comes back into it.
function H.reload()
	local saved = H.logout()
	H.boot({ carry = true, saved = saved, isReload = true })
	Mock.savedText = saved
end

-- Logout, `away` seconds out of the game, and a new login (not a /reload). `change` runs while out of the game, on the
-- world only (the clock, the group, a fight that ended).
function H.relog(away, change)
	local saved = H.logout()
	Mock.StepClock(away or 0)
	if change then change() end
	Mock.world.now = Mock.Now() / 1e6
	H.boot({ carry = true, saved = saved })
	Mock.savedText = saved
end

-- Test files -------------------------------------------------------------------------------------------------------
-- Test files see: the assertion library, Mock, Fight (Tests/lib/fight.lua), Raid, CSV (Tests/lib/csv.lua), the game's
-- globals, and (while the game is not built, e.g. when the file is first loaded) the plain Lua library.
local plainLua = { string = true, table = true, math = true, coroutine = true }
for _, name in ipairs(STD_GLOBALS) do plainLua[name] = true end

local testEnv = setmetatable({ T = T, Mock = Mock }, {
	__index = function(_, key)
		local v = T[key]
		if v ~= nil then return v end
		v = E[key]
		if v == nil and plainLua[key] then return _G[key] end
		return v
	end,
	__newindex = function(_, key, value) E[key] = value end,
})

-- The bytes of a file of the repository ("AzerothThreatwarden/Media/dash.tga"), nil when it is not there: for the
-- checks on files that are not Lua (the textures and fonts, the specification).
T.readFile = function(path)
	local ok, data = pcall(cfg.readfile, cfg.root .. "/" .. path)
	if ok then return data end
	return nil
end

-- true when the long scenarios run too (run_tests.py --long, or AZTW_LONG=1).
T.long = cfg.long == true

local currentSetups = {}
T.log = function(...)
	local parts = { ... }
	for i = 1, select("#", ...) do parts[i] = tostring(parts[i]) end
	cfg.log("    " .. table.concat(parts, " ") .. "\n")
end

-- How many Lua VM instructions fn() runs, counted in blocks of `step` (100 by default): a measure of work that does not
-- depend on the machine, for the budgets (Tests/long/). Every coroutine of the game is counted (above): those made before
-- get the hook here, those made meanwhile when they are made. The addon's own slices start their block again at each resume.
T.instructions = function(fn, step)
	step = step or 100
	local before, beforeStep = hookNow, stepNow
	local library = E.coroutine
	local resume = library and library.resume
	if resume then
		library.resume = function(thread, ...)
			debug.sethook(thread, measureHook, "", step)
			threads[thread] = true
			return resume(thread, ...)
		end
	end
	measured, measureStep = 0, step
	arm(measureHook, step)
	local ok, err = pcall(fn)
	arm(before, beforeStep)
	local count = measured
	work, measured, measureStep = work + count * step, 0, 0
	if resume then library.resume = resume end
	if not ok then error(err, 0) end
	return count * step
end

-- A Lua error caught by the client's error handler fails the test that left it behind.
local function checkErrors()
	local errors = Mock.errors
	if errors and #errors > 0 then
		local extra = #errors > 1 and (" (+" .. (#errors - 1) .. " more)") or ""
		error("Lua error caught by the client's error handler" .. extra .. ": " .. errors[1].message .. "\n"
			.. errors[1].stack, 0)
	end
end

-- Nothing of the addon may write where other players read (ADR 0001) but the announcement of ADR 0033, whose tests say so
-- with Mock.chat.expected: any other test that leaves a call of SendChatMessage behind fails (Tests/mock/63_chat.lua).
local function checkChat()
	local chat = Mock.chat
	if chat and chat.calls > 0 and not chat.expected then
		error("the addon wrote in chat " .. chat.calls .. " time(s): "
			.. (chat.sent[1] and (chat.sent[1].channel .. " " .. chat.sent[1].text) or "refused by the client"), 0)
	end
end

-- The settled size of the Lua state (KB).
T.memoryKB = H.memoryKB

-- Boots a fresh client again inside a test (new world), keeping the setups of the enclosing groups.
T.boot = function(extraSetup)
	checkErrors()   -- the new world would forget them
	checkChat()
	local setups = { unpack(currentSetups) }
	if extraSetup then setups[#setups + 1] = extraSetup end
	H.boot({ setups = setups })
end

rawset(testEnv, "Fight", loadChunk(cfg.fightPath, "Tests/lib/fight.lua", testEnv)(Mock))
rawset(testEnv, "Raid", loadChunk(cfg.raidPath, "Tests/lib/raid.lua", testEnv)(Mock))
rawset(testEnv, "CSV", loadChunk(cfg.csvPath, "Tests/lib/csv.lua", testEnv)())

local function matchesFilter(name)
	local filter = cfg.filter
	return filter == "" or name:lower():find(filter:lower(), 1, true) ~= nil
end

local function handler(err)
	return { message = tostring(err), trace = debug.traceback("", 2) }
end

local function runTest(fullName, setups, fn, totals)
	currentSetups = setups
	local ok, failure = xpcall(function()
		H.boot({ setups = setups })
		fn()
		checkErrors()
		checkChat()
	end, handler)
	if ok then
		totals.passed = totals.passed + 1
		cfg.log("  ok    " .. fullName .. "\n")
	else
		totals.failed = totals.failed + 1
		cfg.log("  FAIL  " .. fullName .. "\n")
		for line in (failure.message .. "\n"):gmatch("(.-)\n") do
			if line ~= "" then cfg.log("          " .. line .. "\n") end
		end
		if cfg.verbose then
			cfg.log("          " .. failure.trace:gsub("\n", "\n          ") .. "\n")
		end
	end
end

-- The filter matches "file > group > test"; the log shows the file once, then "group > test".
local function walk(node, path, setups, fileName, totals)
	local own = { unpack(setups) }
	for _, s in ipairs(node.setups) do own[#own + 1] = s end
	for _, child in ipairs(node.children) do
		local childPath = path
		if child.name ~= "" then childPath = (path ~= "" and path .. " > " or "") .. child.name end
		if child.kind == "group" then
			walk(child, childPath, own, fileName, totals)
		elseif matchesFilter(fileName .. " > " .. childPath) then
			if totals.header ~= fileName then
				totals.header = fileName
				cfg.log(fileName .. "\n")
			end
			runTest(childPath, own, child.fn, totals)
		end
	end
end

local function loadTests(file)
	local root = T._reset()
	local ok, err = pcall(function() loadChunk(file.path, file.name, testEnv)() end)
	return ok and root, err
end

-- How many tests of the file `index` (in cfg.testFiles) match the filter, without running them; nil when it does not
-- load (H.runFile says why).
function H.countTests(index)
	local file = cfg.testFiles[index]
	local root = loadTests(file)
	if not root then return nil end
	local function count(node, path)
		local n = 0
		for _, child in ipairs(node.children) do
			local childPath = path
			if child.name ~= "" then childPath = (path ~= "" and path .. " > " or "") .. child.name end
			if child.kind == "group" then
				n = n + count(child, childPath)
			elseif matchesFilter(file.name .. " > " .. childPath) then
				n = n + 1
			end
		end
		return n
	end
	return count(root, "")
end

-- Runs the test file `index`; returns passed, failed.
function H.runFile(index)
	local file = cfg.testFiles[index]
	local totals = { passed = 0, failed = 0 }
	local root, err = loadTests(file)
	if root then
		walk(root, "", {}, file.name, totals)
	else
		totals.failed = 1
		cfg.log(file.name .. "\n  FAIL  (could not load the file)\n          " .. tostring(err) .. "\n")
	end
	return totals.passed, totals.failed
end

return H
