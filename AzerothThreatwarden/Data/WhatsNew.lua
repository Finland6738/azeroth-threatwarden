-- WhatsNew: whether there is news to show after an update, and when (M25.3, SPEC-13 §3, §4, §6, ADR 0036). Lua 5.1.
-- Threatwarden's own. No frame, no game event, no Bus listener, no game API but through Core/Compat.lua.
--
-- The window, the texts and the logo are in a folder of their own, AzerothThreatwarden_News, that the game does not load at the
-- login (## LoadOnDemand). This file decides; the folder shows. At the login seven questions (§3.1), the first *no* ends it all
-- and nothing stays running; after seven *yes* the tick `news` looks for a quiet moment (§3.2), then the folder is loaded and in
-- the frame after that its view opens. The version is written as seen only once the window is on the screen (WN-01).
--
--   WhatsNew.RegisterView(view)   the folder's view, once: { Open(request) }; request = { running, seen, byHand }, the answer
--                                 is true when the window is on the screen
--   WhatsNew.Open(done)           by hand (*Info*, M25.6): also with the player's switch off; done(ok, why) once it is known
--   WhatsNew.Reason()             the first reason to wait now, and its detail; nil in a quiet moment
--   WhatsNew.Version(text)        "v0.24.0-rc.1" -> "0.24.0"; nil for anything that is not a version (a development copy)
--   WhatsNew.Compare(a, b)        below 0, 0 or above 0; "" (not known) comes before every version
--   WhatsNew.state                the fixed word of where it stands, for /atw debug and for *Info*:
--     "off" the player's switch · "dev" a development copy · "read-only" · "first" a new installation · "seen" · "missing" the
--     folder is not there · "version" of another version · "unknown" the folder does not say its latest news · "nothing" to
--     show · "waiting" · "late" no quiet moment in five minutes · "loading" · "open" · "disabled" unticked · "failed"
--
-- One attempt to load for each session, by itself or by hand (§6.3): after a failure the answer stays the same until the
-- next login or /reload. Never EnableAddOn or anything else that changes the AddOns list: an unticked folder was a choice.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local WhatsNew = {}
ns.WhatsNew, ns.modules.WhatsNew = WhatsNew, WhatsNew

local Compat, Config, Features, Scheduler = ns.Compat, ns.Config, ns.Features, ns.Scheduler
local type, tonumber, pcall = type, tonumber, pcall

-- The folder and its title in the AddOns list are the owner's to confirm (SPEC-09 Q161): they change here, in the folder and
-- in its .toc.
WhatsNew.MODULE = "AzerothThreatwarden_News"
WhatsNew.MODULE_TITLE = "Azeroth Threatwarden: News"
WhatsNew.MODULE_API = 1                -- the version of the interface with the folder (Module.lua's API)
WhatsNew.SWITCH = "news"
WhatsNew.LATEST = "X-News-Latest"      -- the field of its TOC: the newest version that has something to say, or "none"
WhatsNew.TICK = "news"
WhatsNew.AFTER = 10                    -- seconds from the login, counted by the tick (1 Hz): nothing is loaded before
WhatsNew.QUIET = 3                     -- quiet ticks in a row
WhatsNew.GIVE_UP = 300                 -- seconds, then it is for the next login
local SETTING, SEEN = "account.settings.features.news", "account.newsSeen"

if ns.MODULES then ns.MODULES[WhatsNew.MODULE] = WhatsNew.MODULE_API end
if ns.MODULE_SWITCH then ns.MODULE_SWITCH[WhatsNew.MODULE] = WhatsNew.SWITCH end

WhatsNew.state = "off"
WhatsNew.view = nil
local seconds, quiet = 0, 0     -- since the login, and the quiet ticks in a row
local failure, detail = nil, nil   -- why the one attempt failed, and the client's word
local busy = false              -- the folder was asked for, its view opens in a coming frame

---------------------------------------------------------------------------------------------------------------------
-- Versions
---------------------------------------------------------------------------------------------------------------------
local function numbers(text)
	local major, minor, patch, rest = text:match("^v?(%d+)%.(%d+)%.(%d+)(.*)$")
	if not major or (rest ~= "" and not rest:find("^%-[%w%.%-]+$")) then return nil end
	return tonumber(major), tonumber(minor), tonumber(patch)
end

function WhatsNew.Version(text)
	if type(text) ~= "string" then return nil end
	local major, minor, patch = numbers(text)
	return major and ("%d.%d.%d"):format(major, minor, patch) or nil
end

function WhatsNew.Compare(a, b)
	local a1, a2, a3 = numbers(a)
	local b1, b2, b3 = numbers(b)
	if not a1 or not b1 then return (a1 and 1 or 0) - (b1 and 1 or 0) end
	if a1 ~= b1 then return a1 - b1 end
	if a2 ~= b2 then return a2 - b2 end
	return a3 - b3
end
local Compare = WhatsNew.Compare

---------------------------------------------------------------------------------------------------------------------
-- The seven questions of the login (§3.1)
---------------------------------------------------------------------------------------------------------------------
-- The player's switch; like every key of the *Features* page it does not count while that page is not in the version.
local function wanted()
	return not Features.On("featuretoggles") or Config:Get(SETTING) ~= false
end

-- Writes the running version as seen; never a lower one, nothing for a development copy or with the switch off (FT-03).
local function markSeen(running)
	if running and wanted() and Compare(running, Config:Get(SEEN) or "") > 0 then Config:Set(SEEN, running) end
end

-- nil when the folder is there and of the addon's own version, else "missing" or "version": read from its TOC, nothing is
-- loaded.
local function folder(own)
	local version = Compat.AddonField(WhatsNew.MODULE, "Version")
	if version == nil then return "missing" end
	return version ~= own and "version" or nil
end

local function ask()
	if not wanted() then return "off" end
	local own = Compat.AddonVersion()
	local running = WhatsNew.Version(own)
	if not running then return "dev" end
	if Config:IsReadOnly("account") then return "read-only" end
	if Config.found.account == "none" then
		Config:Set(SEEN, running)
		return "first"
	end
	local seen = Config:Get(SEEN) or ""
	if Compare(running, seen) <= 0 then return "seen" end
	local why = folder(own)
	if why then return why end
	local field = Compat.AddonField(WhatsNew.MODULE, WhatsNew.LATEST)
	local latest = WhatsNew.Version(field)
	if not latest and field ~= "none" then return "unknown" end   -- not an answer: nothing is taken as seen
	-- a version of the data above the one that runs is ignored (§4.2)
	if not latest or Compare(latest, seen) <= 0 or Compare(latest, running) > 0 then
		Config:Set(SEEN, running)
		return "nothing"
	end
	return "waiting"
end

---------------------------------------------------------------------------------------------------------------------
-- The quiet moment (§3.2)
---------------------------------------------------------------------------------------------------------------------
local function shown(window)   -- `window`: the module of one of the addon's windows, or nil
	return window ~= nil and window:IsShown() == true
end

-- The first reason to wait: a fixed word and, for a window, which one. The Monitor, the mob window, the strip and the plates are
-- no reason: they are overlays that many players keep open. Allocation-free: it runs in the tick.
function WhatsNew.Reason()
	local locked, known = Compat.InCombatLockdown()
	if ns.addon.inCombat or locked or not known then return "combat" end
	if Compat.InstanceType() ~= "none" then return "instance" end
	if Compat.Screen.Cinematic() then return "cinematic" end
	if Compat.Screen.Hidden() ~= false then return "hidden" end
	local window = Compat.Screen.Window()
	if window then return "window", window end
	if shown(ns.SettingsWindow) or shown(ns.ReplayWindow) or shown(ns.ExportBox) or shown(ns.DiagnosticsBox) then return "own" end
	if ns.Demo and ns.Demo.IsActive() then return "demo" end
	return nil
end

local begin   -- loads the folder, below

local function tick()
	seconds = seconds + 1
	if busy then return end   -- the player asked for it a moment ago
	if not wanted() then   -- turned off meanwhile: off means off at once
		WhatsNew.state = "off"
		Scheduler.Stop(WhatsNew.TICK)
		return
	end
	quiet = WhatsNew.Reason() == nil and quiet + 1 or 0
	if quiet >= WhatsNew.QUIET and seconds >= WhatsNew.AFTER then
		Scheduler.Stop(WhatsNew.TICK)
		begin(false)
	elseif seconds >= WhatsNew.GIVE_UP then
		WhatsNew.state = "late"
		Scheduler.Stop(WhatsNew.TICK)
	end
end

local function wait()
	quiet = 0
	WhatsNew.state = Scheduler.Start(WhatsNew.TICK, 1, tick) and "waiting" or "failed"
end

---------------------------------------------------------------------------------------------------------------------
-- The folder (§6): loaded once, its view opened in the frame after
---------------------------------------------------------------------------------------------------------------------
-- Returns whether the view was taken: one only, a table with Open.
function WhatsNew.RegisterView(view)
	if WhatsNew.view ~= nil or type(view) ~= "table" or type(view.Open) ~= "function" then return false end
	WhatsNew.view = view
	return true
end

local WORDS = { DISABLED = "disabled", MISSING = "missing" }

local function fail(why, done)
	failure = why
	WhatsNew.state = why
	Scheduler.Stop(WhatsNew.TICK)
	if done then done(false, why) end
end

local function show(byHand, done, before)
	busy = false
	local view = WhatsNew.view
	if not view then
		return fail(ns.moduleState[WhatsNew.MODULE] == "version" and "version" or "failed", done)
	end
	-- the moment may be over since the last tick: the folder is loaded, the wait goes on
	if byHand then
		if WhatsNew.Reason() == "combat" then
			WhatsNew.state = before
			if done then done(false, "combat") end
			return
		end
	elseif WhatsNew.Reason() then
		return wait()
	end
	local running = WhatsNew.Version(Compat.AddonVersion())
	local ok, answer = pcall(view.Open, { running = running, seen = Config:Get(SEEN) or "", byHand = byHand })
	if not ok and ns.Diagnostics then ns.Diagnostics.Record("news: " .. Compat.CleanText(answer)) end
	if not ok or answer ~= true then return fail("failed", done) end
	Scheduler.Stop(WhatsNew.TICK)
	WhatsNew.state = "open"
	markSeen(running)
	if done then done(true) end
end

function begin(byHand, done)
	if not WhatsNew.view then
		local loaded, why = Compat.LoadAddon(WhatsNew.MODULE)
		-- the folder's own word (its view, or the join refused) counts more than the client's
		if loaded == false and not WhatsNew.view and ns.moduleState[WhatsNew.MODULE] ~= "version" then
			detail = why
			return fail(WORDS[why] or "failed", done)
		end
	end
	local before = WhatsNew.state
	busy, WhatsNew.state = true, "loading"
	local function next() show(byHand, done, before) end
	if not Scheduler.Frame(next) then next() end
end

-- Opens the news because the player asked (*Info*, M25.6), whatever the switch and the version seen. done(ok, why): true once
-- the window is on the screen, else false and "combat", "loading", "missing", "version", "disabled" or "failed" (§6.3).
function WhatsNew.Open(done)
	done = type(done) == "function" and done or nil
	local why = failure
	if not Features.On(WhatsNew.SWITCH) then why = "off"
	elseif busy then why = "loading"
	elseif not why and WhatsNew.Reason() == "combat" then why = "combat"
	elseif not why and not WhatsNew.view then why = folder(Compat.AddonVersion()) end
	if why then
		if done then done(false, why) end
		return false
	end
	begin(true, done)
	return true
end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, section *News*, only with the switch on: versions, fixed words and seconds (§6.3)
---------------------------------------------------------------------------------------------------------------------
function WhatsNew.DebugLines()
	if not wanted() and WhatsNew.view == nil then return { "news: off (setting)" } end
	local why, which = WhatsNew.Reason()   -- also when nothing waits: how the reasons are tried in the game
	local own, there = Compat.AddonVersion(), Compat.AddonField(WhatsNew.MODULE, "Version")
	local seen = Config:Get(SEEN)
	local lines = {
		("news: %s%s"):format(WhatsNew.state, detail and " (" .. detail .. ")" or ""),
		("running %s · seen %s"):format(WhatsNew.Version(own) or "development copy", seen ~= "" and seen or "not known"),
		("folder: %s · latest news %s · %s"):format(there == nil and "missing" or WhatsNew.Version(there) or "development copy",
			Compat.CleanText(Compat.AddonField(WhatsNew.MODULE, WhatsNew.LATEST) or "not said"),
			WhatsNew.view and "loaded" or "not loaded"),
		("waited %d s · now: %s%s"):format(seconds, why or "quiet", which and " (" .. which .. ")" or ""),
	}
	if not select(2, Compat.Screen.Window()) then lines[#lines + 1] = "the game does not say which windows are open (GetUIPanel)" end
	return lines
end

-- PLAYER_LOGIN. Nothing with the switch off.
function WhatsNew.Enable()
	if not Features.On(WhatsNew.SWITCH) then return false end
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection("News", WhatsNew.DebugLines) end
	WhatsNew.state = ask()
	if WhatsNew.state == "waiting" then wait() end
	return true
end
if ns.OnEnable then ns.OnEnable(WhatsNew.Enable) end

if ns.addon then ns.addon.WhatsNew = WhatsNew end
