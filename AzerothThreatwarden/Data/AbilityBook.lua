-- AbilityBook: the threat tools the character knows (SPEC-04 §9.1, §9.5, §9.8; CA-01-CA-03, CA-09, CA-10; ADR 0003).
-- Lua 5.1, no frame, no OnUpdate. Behind the `classadvice` switch (ADR 0014), off until M16.R and the answer of probe
-- P15. Threatwarden's own.
--
-- What it knows is DETECTED: the client says the character knows a spell of the table (Data/Abilities.lua). Nothing is
-- guessed from the class: only a readable `true` of Compat.Spell.Known makes a tool (CA-01); `false`, nil, a secret,
-- an error or a missing function is "not known" and yields no tool.
--
--   The class    Compat.Unit.ClassBase("player") picks the rows of the table. Secret, nil, missing or a class without
--                rows: an empty book (only the general advice), with the reason for /atw debug.
--   The book     for each row of the class, the highest rank known (the first identifier of `ids` with a readable
--                true); a row with no readable true is "not known" (every answer readable) or "not readable" (some
--                answer secret, nil, failing or missing). AbilityBook.For(kind) gives the tools of a kind that are
--                known, in table order: a list made once per class and refilled at each rebuild (never a new table).
--                A tool: { row, kind, id, area, target, ready, usable }; `id` is the known identifier.
--   Ready        asked only for the tool the Coach is about to show or shows (§9.8): AbilityBook.Check(tool) sets
--                tool.ready to "ready", "not-ready" or "not-readable" (CA-02: only a readable answer says ready or
--                not) and tool.usable to true, false or nil (only a readable false sets it aside, CA-03), with at
--                most 2 game calls. AbilityBook.Watch(tool) keeps one tool checked again at the readiness events.
--   When         rebuilt at PLAYER_ENTERING_WORLD, SPELLS_CHANGED, LEARNED_SPELL_IN_SKILL_LINE, PLAYER_LEVEL_UP and
--                PLAYER_TALENT_UPDATE, at most once a second (a later event waits for the rest of the second); the
--                watched tool is checked again at SPELL_UPDATE_COOLDOWN, SPELL_UPDATE_USABLE and
--                UPDATE_SHAPESHIFT_FORM, at most once a second. No payload is read. Never at the monitor's tick.
--   Bus          ABILITY_BOOK_CHANGED() when the class, a known tool, or the readiness of the watched tool changes;
--                ABILITY_TOOL_CHECKED() after each check of the watched tool at an event (M16.4: the drawn cooldown).
--   Capability   `abilities` (SPEC-01 §8.4): available at the first readable answer of the class and the known call,
--                restricted when one answers secret (only from unknown), missing when the client has neither call.
--   Never        a spell name kept, saved or put on the Bus (CA-08, CA-09): the book holds row codes and identifiers;
--                a cast, an aura or the combat log (F9, F10).
--
-- Switch off, Coach off (switch or setting) or settings.advice.enabled off (CA-10): no listener of the readiness, no
-- game event, no call of F1-F8, an empty book. A missing settings.advice.enabled reads as its default, on
-- (Config.ADVICE_DEFAULTS).
--
-- Tactical tools (SPEC-04 §10.3, §10.4, §10.8; M17.3): with the `tactics` switch (Features.Tactics, only with
-- `classadvice`) and settings.tactics.enabled not false (nil until M17.5: on), the rows of Abilities.TACTIC_ROWS join
-- the class's rows; a tool keeps the row's `form`, `creatures`, `outdoors` and `removes`. AbilityBook.For(kind, form)
-- gives the tools of a kind, or of one form of `control`; AbilityBook.Fits(tool, creature, outdoors) applies TA-09
-- (a row with `creatures` only for a readable creature id of Abilities.CREATURE) and TA-10 (a row `outdoors` only for
-- a readable true of IsOutdoors). Off: no tactical row, the book of v0.16.0 (TA-13).
--
-- The tools that stop a cast (M18.9, SPEC-10 §7.1): AbilityBook.CastStopCooling() says whether the character knows one of
-- X1's tools and none of them is ready; asked again only after a readiness event, a rebuild or the end of the cooldown.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local AbilityBook = {}
ns.AbilityBook, ns.modules.AbilityBook = AbilityBook, AbilityBook

local Compat = ns.Compat
local type, ipairs, pairs = type, ipairs, pairs

-- The constants of SPEC-04 §9.8, one place each.
AbilityBook.REBUILD_EVERY = 1   -- seconds: at most one rebuild a second
AbilityBook.CHECK_EVERY = 1     -- seconds: at most one readiness check of the watched tool a second
-- The spell bank of the known call (SPEC-09 Q88): nil is the client's default, the character's own book (Player).
AbilityBook.BANK = nil

AbilityBook.REBUILD_EVENTS = { "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE",
	"PLAYER_LEVEL_UP", "PLAYER_TALENT_UPDATE" }
AbilityBook.READY_EVENTS = { "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE", "UPDATE_SHAPESHIFT_FORM" }
AbilityBook.READY_STATES = { "ready", "not-ready", "not-readable" }
AbilityBook.COACH_SETTING = "account.settings.coach.enabled"
AbilityBook.ADVICE_SETTING = "account.settings.advice.enabled"
AbilityBook.TACTICS_SETTING = "account.settings.tactics.enabled"

AbilityBook.enabled = false     -- the Bus listeners are there (switch on, PLAYER_LOGIN)
AbilityBook.active = false      -- the book reads (switch, Coach and setting on)
AbilityBook.why = "off"         -- why it does not read: "switch", "coach", "setting"; nil while active
AbilityBook.class = nil         -- the classFilename read last, nil when unknown
AbilityBook.classReason = "off" -- why there is no class: "secret", "nil", "missing", "error", "off"; nil with one
AbilityBook.registered = {}     -- game event -> true while registered
AbilityBook.watched = nil       -- the tool checked again at the readiness events
AbilityBook.also = {}           -- the tools the plates' advice uses or sets aside, checked again with it (M15.7)
AbilityBook.alsoCount = 0
AbilityBook.tactics = false     -- the tactical rows are in the book (switch `tactics` and its setting on)

-- The rows of the class with what the last rebuild found: { row = <the table's row>, tool = <its tool>, status =
-- "known", "not-known" or "not-readable", reason = the first reason of an unreadable answer }.
AbilityBook.rows = {}
-- kind -> the list of known tools, in table order (made once; refilled at each rebuild).
AbilityBook.byKind = {}
-- form of `control` -> the list of its known tools, in table order (M17.3; made once, refilled at each rebuild).
AbilityBook.byForm = {}

-- Counters for /atw debug (numbers only, CA-09).
AbilityBook.stats = { rebuilds = 0, events = 0, checks = 0, deferred = 0, changes = 0 }
-- kind -> { ready = n, ["not-ready"] = n, ["not-readable"] = n }: the answers of F5 per kind.
AbilityBook.readyStats = {}
-- kind -> how many times the Coach showed a tool of it (M16.4 counts it).
AbilityBook.shown = {}

local stats, readyStats = AbilityBook.stats, AbilityBook.readyStats
local KINDS = ns.Abilities and ns.Abilities.KINDS or { "drop", "lower", "taunt", "protect" }
local TACTIC_KINDS = ns.Abilities and ns.Abilities.TACTIC_KINDS or {}
local FORMS = ns.Abilities and ns.Abilities.FORMS or {}
for _, list in ipairs({ KINDS, TACTIC_KINDS }) do
	for _, kind in ipairs(list) do
		AbilityBook.byKind[kind] = {}
		readyStats[kind] = { ready = 0, ["not-ready"] = 0, ["not-readable"] = 0 }
		AbilityBook.shown[kind] = 0
	end
end
for _, form in ipairs(FORMS) do AbilityBook.byForm[form] = {} end

local rowsClass = false      -- the class whose rows are in AbilityBook.rows (false: none yet)
local rowsTactics = false    -- whether those rows hold the tactical ones
local lastRebuild = nil      -- Compat.Now() of the last rebuild
local rebuildWaiting = false -- a rebuild is due at the end of the second
local lastCheck = nil        -- Compat.Now() of the last readiness check at an event
local checkWaiting = false

local function switchOn() return ns.Features ~= nil and ns.Features.On("classadvice") end
AbilityBook.On = switchOn

local function emit()
	stats.changes = stats.changes + 1
	if ns.Bus then ns.Bus.Emit("ABILITY_BOOK_CHANGED") end
end

---------------------------------------------------------------------------------------------------------------------
-- The book
---------------------------------------------------------------------------------------------------------------------
-- The rows of a class and their tools: made once per class (cold: a class changes at login only, the tactical rows
-- with the switch or its setting). A tactical tool keeps its row's form, creatures, outdoors and removes (M17.3).
local function makeRows(class, tactics)
	local rows = AbilityBook.rows
	for i = #rows, 1, -1 do rows[i] = nil end
	AbilityBook.watched = nil   -- a tool of the old class is no tool of the book
	local Abilities = ns.Abilities
	if class and Abilities then
		for _, row in ipairs(Abilities.ForClass(class, tactics)) do
			local tool = { row = row.row, kind = row.kind, id = false, area = row.area == true,
				target = Abilities.Target(row), ready = false, usable = nil, form = row.form or false,
				creatures = row.creatures or false, outdoors = row.outdoors == true, removes = row.removes or false }
			rows[#rows + 1] = { row = row, tool = tool, status = "not-known", reason = false }
		end
	end
	rowsClass, rowsTactics = class or false, tactics and true or false
end

-- Empties the lists of the kinds and forms (the tables stay).
local function clearKinds()
	for _, list in pairs(AbilityBook.byKind) do
		for i = #list, 1, -1 do list[i] = nil end
	end
	for _, list in pairs(AbilityBook.byForm) do
		for i = #list, 1, -1 do list[i] = nil end
	end
end

-- The capability `abilities` from what a rebuild read: a readable answer proves it, a secret one restricts it (only
-- from unknown), a missing known call makes it missing.
local function capability(readable, secret, missing)
	local state = Compat.Capability("abilities")
	if missing and not readable then
		Compat:SetCapability("abilities", "missing", "class or known call missing")
	elseif readable then
		Compat:SetCapability("abilities", "available", nil)
	elseif secret and state == "unknown" then
		Compat:SetCapability("abilities", "restricted", "secret answers")
	end
end

-- One row: the highest rank with a readable true, or why none. Returns the known id (or false), the status, the
-- first unreadable reason, and whether any answer was readable, secret or missing.
local function readRow(row)
	local readable, secret, missing, reason = false, false, false, false
	local ids = row.ids
	for i = 1, #ids do
		local known, why = Compat.Spell.Known(ids[i], AbilityBook.BANK)
		if known == true then return ids[i], "known", false, true, secret, missing end
		if why then
			reason = reason or why
			if why == "secret" then secret = true elseif why == "missing" then missing = true end
		else
			readable = true
		end
	end
	if reason then return false, "not-readable", reason, readable, secret, missing end
	return false, "not-known", false, readable, secret, missing
end

-- Rebuilds the book now. Returns whether something changed (and then emitted ABILITY_BOOK_CHANGED).
function AbilityBook.Rebuild()
	if not AbilityBook.active then return false end
	stats.rebuilds = stats.rebuilds + 1
	lastRebuild = Compat.Now()
	local class, why = Compat.Unit.ClassBase("player")
	local changed = false
	if class ~= AbilityBook.class then changed = true end
	AbilityBook.class, AbilityBook.classReason = class, class and nil or why
	local tactics = AbilityBook.tactics
	if (class or false) ~= rowsClass or tactics ~= rowsTactics then
		makeRows(class, tactics)
		changed = true
	end
	local knownReadable, anySecret, anyMissing = false, why == "secret", why == "missing"
	clearKinds()
	for _, entry in ipairs(AbilityBook.rows) do
		local id, status, reason, readable, secret, missing = readRow(entry.row)
		local tool = entry.tool
		if tool.id ~= id or entry.status ~= status then
			changed = true
			tool.ready, tool.usable = false, nil
		end
		tool.id, entry.status, entry.reason = id, status, reason
		knownReadable = knownReadable or readable or status == "known"
		anySecret = anySecret or secret
		anyMissing = anyMissing or missing
		if id then
			local list = AbilityBook.byKind[tool.kind]
			if list then list[#list + 1] = tool end
			local forms = tool.form and AbilityBook.byForm[tool.form]
			if forms then forms[#forms + 1] = tool end
		end
	end
	if AbilityBook.watched and not AbilityBook.watched.id then AbilityBook.watched = nil end
	-- proven: the class reads and, with rows, a known call answered readably (a class without rows asks no spell)
	local proven = class ~= nil and (#AbilityBook.rows == 0 or knownReadable)
	capability(proven, anySecret, anyMissing)
	if changed then
		AbilityBook.StopChanged()
		emit()
	end
	return changed
end

-- The known tools of a kind, in table order (the book's own list: read it, never keep or change it); with `form`, the
-- tools of that form of `control` only. An empty list for an unknown kind or form, while the book does not read, and
-- for a tactical kind while the tactical rows are not in the book.
local EMPTY = {}
function AbilityBook.For(kind, form)
	if not AbilityBook.active then return EMPTY end
	if not AbilityBook.tactics and ns.Abilities and ns.Abilities.IsTactic(kind) then return EMPTY end
	if form ~= nil then
		if kind ~= "control" then return EMPTY end
		return AbilityBook.byForm[form] or EMPTY
	end
	return AbilityBook.byKind[kind] or EMPTY
end

-- Whether a tool may be shown for a mob (TA-09, TA-10): `creature` is the readable creature id of the mob (nil when
-- unknown), `outdoors` the readable answer of IsOutdoors (nil when unknown). A tool with `creatures` fits only a
-- readable id of Abilities.CREATURE for one of its words (none before P16, SPEC-09 Q98); a tool `outdoors` only a
-- readable true. Any other tool fits.
function AbilityBook.Fits(tool, creature, outdoors)
	if type(tool) ~= "table" then return false end
	if tool.outdoors and outdoors ~= true then return false end
	if tool.creatures then
		local Abilities = ns.Abilities
		return Abilities ~= nil and Abilities.FitsCreature(tool, creature)
	end
	return true
end

-- How many tools the book knows now (the card's line of M16.5).
function AbilityBook.Count()
	if not AbilityBook.active then return 0 end
	local n = 0
	for _, list in pairs(AbilityBook.byKind) do n = n + #list end
	return n
end

-- Asks F5 and F7 for one known tool (at most 2 game calls): tool.ready "ready", "not-ready" or "not-readable",
-- tool.usable true, false or nil. Returns tool.ready, or nil for a tool the book does not know.
function AbilityBook.Check(tool)
	if not AbilityBook.active or type(tool) ~= "table" or not tool.id then return nil end
	stats.checks = stats.checks + 1
	local ready = Compat.Spell.Ready(tool.id)
	local state = ready == true and "ready" or (ready == false and "not-ready" or "not-readable")
	local usable = Compat.Spell.Usable(tool.id)
	tool.ready, tool.usable = state, usable
	local counts = readyStats[tool.kind]
	if counts then counts[state] = counts[state] + 1 end
	return state
end

-- Keeps the tools of `list` (its first `n`) checked again with the watched one (M15.7: the tools of the advice above the
-- plates' names, which may be several at once). The list is copied into the book's own (nothing allocated).
function AbilityBook.WatchAlso(list, n)
	local also = AbilityBook.also
	n = AbilityBook.active and type(n) == "number" and n or 0
	for i = 1, n do also[i] = list[i] end
	for i = #also, n + 1, -1 do also[i] = nil end
	AbilityBook.alsoCount = n
	return n
end

-- Keeps `tool` checked again at the readiness events (nil: none). Checks it now, unless the caller has just done it
-- (`checked`: the Coach choosing a tool, M16.4).
function AbilityBook.Watch(tool, checked)
	if not AbilityBook.active or type(tool) ~= "table" or not tool.id then
		AbilityBook.watched = nil
		return nil
	end
	AbilityBook.watched = tool
	if checked then return tool.ready end
	return AbilityBook.Check(tool)
end

---------------------------------------------------------------------------------------------------------------------
-- Is every tool that stops a cast on cooldown (M18.9)? For the look of the cast bars of the plates.
---------------------------------------------------------------------------------------------------------------------
-- The view's function while a cast bar is on screen, else false: called when the answer changes.
AbilityBook.onStop = false
local stopStale, stopCooling, stopLeft = true, false, nil
local stopAt = false          -- when the pending timer is due
local STOP_SOONEST, STOP_AGAIN = 0.05, 1   -- seconds: the shortest timer, and the wait when the time left is not readable

-- Is a tool of the list not on cooldown (ready, or not readable)? Keeps the shortest time left of the others. A tool
-- for some creatures or out of doors only (TA-09, TA-10) says nothing of a mob nobody named: it does not count.
local known
local function oneReady(list)
	for i = 1, #list do
		local tool = list[i]
		if not tool.creatures and not tool.outdoors then
			known = true
			if Compat.Spell.Ready(tool.id) ~= false then return true end
			local left = Compat.Spell.Left(tool.id) or STOP_AGAIN
			if not stopLeft or left < stopLeft then stopLeft = left end
		end
	end
	return false
end

local stopTimer

-- True only when the character knows such a tool and a readable answer says that none is ready: false without a tool,
-- with one ready, with an answer that is not readable, and while the book or its tactical rows are off.
function AbilityBook.CastStopCooling()
	if stopStale then
		stopStale, known, stopLeft = false, false, nil
		local For = AbilityBook.For
		stopCooling = not (oneReady(For("interrupt")) or oneReady(For("silence")) or oneReady(For("control", "stun")))
			and known
		if stopCooling then   -- no event is promised when a cooldown ends: one timer for the first that does
			local left = stopLeft > STOP_SOONEST and stopLeft or STOP_SOONEST
			local due = Compat.Now() + left
			if not stopAt or due < stopAt then
				stopAt = due
				Compat.After(left, stopTimer)
			end
		end
	end
	return stopCooling
end

-- What it said may have changed: asked again now when a cast bar is on screen, else at the next cast.
local function stopChanged()
	stopStale = true
	local was, fn = stopCooling, AbilityBook.onStop
	if fn and AbilityBook.CastStopCooling() ~= was then fn() end
end

stopTimer = function()
	if not stopAt or Compat.Now() < stopAt - STOP_SOONEST then return end   -- a sooner one took its place
	stopAt = false
	stopChanged()
end
AbilityBook.StopChanged = stopChanged

---------------------------------------------------------------------------------------------------------------------
-- When it reads (§9.8)
---------------------------------------------------------------------------------------------------------------------
local function setting(path)
	local Config = ns.Config
	if not (Config and Config.Get) then return true end
	return Config:Get(path) ~= false   -- nil: the default (on)
end

-- Why the book does not read now ("switch", "coach", "setting"), or nil.
local function gate()
	if not switchOn() then return "switch" end
	if not (ns.Features and ns.Features.On("coach")) or not setting(AbilityBook.COACH_SETTING) then return "coach" end
	if not setting(AbilityBook.ADVICE_SETTING) then return "setting" end
	return nil
end

local handlers = {}

local function onEvent(event, ...)
	local fn = handlers[event]
	if fn then fn(...) end
end
AbilityBook.OnEvent = onEvent

local function embed()
	if AbilityBook.RegisterEvent then return true end
	local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
	if not AceEvent then return false end
	AceEvent:Embed(AbilityBook)
	return true
end

local function register(list, on)
	for _, event in ipairs(list) do
		if on and not AbilityBook.registered[event] then
			if pcall(AbilityBook.RegisterEvent, AbilityBook, event, onEvent) then AbilityBook.registered[event] = true end
		elseif not on and AbilityBook.registered[event] then
			pcall(AbilityBook.UnregisterEvent, AbilityBook, event)
			AbilityBook.registered[event] = nil
		end
	end
end

local function setEvents(on)
	if on and not embed() then return end
	register(AbilityBook.REBUILD_EVENTS, on)
	register(AbilityBook.READY_EVENTS, on)
end

local function empty()
	clearKinds()
	makeRows(nil, false)
	AbilityBook.class, AbilityBook.classReason, AbilityBook.watched = nil, "off", nil
	AbilityBook.WatchAlso(AbilityBook.also, 0)
	stopChanged()
	rebuildWaiting, checkWaiting, lastRebuild, lastCheck = false, false, nil, nil
end

-- Whether the tactical rows belong in the book: the `tactics` switch (with `classadvice`) and its setting (TA-13).
local function tacticsOn()
	return ns.Features ~= nil and ns.Features.Tactics ~= nil and ns.Features.Tactics()
		and setting(AbilityBook.TACTICS_SETTING)
end
AbilityBook.TacticsOn = tacticsOn

-- Matches the reading with the switch and the settings. Returns whether the book reads.
function AbilityBook.Refresh()
	if not AbilityBook.enabled then return false end
	local why = gate()
	AbilityBook.why = why
	local was = AbilityBook.active
	AbilityBook.active = why == nil
	local tactics = AbilityBook.active and tacticsOn() and true or false
	local tacticsChanged = tactics ~= AbilityBook.tactics
	AbilityBook.tactics = tactics
	setEvents(AbilityBook.active)
	if AbilityBook.active and (not was or tacticsChanged) then
		AbilityBook.Rebuild()
	elseif not AbilityBook.active and was then
		local had = AbilityBook.class ~= nil or #AbilityBook.rows > 0
		empty()
		if had then emit() end
	end
	return AbilityBook.active
end

-- A rebuild event: now, or at the end of the second when one ran less than a second ago.
local function rebuildSoon()
	if not AbilityBook.active then return end
	stats.events = stats.events + 1
	local now = Compat.Now()
	if lastRebuild == nil or now - lastRebuild >= AbilityBook.REBUILD_EVERY then
		AbilityBook.Rebuild()
		return
	end
	if rebuildWaiting then return end
	rebuildWaiting = true
	stats.deferred = stats.deferred + 1
	Compat.After(AbilityBook.REBUILD_EVERY - (now - lastRebuild), function()
		rebuildWaiting = false
		if AbilityBook.active then AbilityBook.Rebuild() end
	end)
end

-- The watched tool checked again; ABILITY_BOOK_CHANGED when what it says changed.
local function recheck()
	local tool = AbilityBook.watched
	if not AbilityBook.active or not (tool or AbilityBook.alsoCount > 0) then return end
	lastCheck = Compat.Now()
	local changed = false
	if tool then
		local ready, usable = tool.ready, tool.usable
		AbilityBook.Check(tool)
		changed = tool.ready ~= ready or tool.usable ~= usable
	end
	local also = AbilityBook.also
	for i = 1, AbilityBook.alsoCount do
		local t = also[i]
		if t ~= tool and t.id then
			local ready, usable = t.ready, t.usable
			AbilityBook.Check(t)
			if t.ready ~= ready or t.usable ~= usable then changed = true end
		end
	end
	if changed then emit() end
	-- the game's cooldown may have changed with nothing readable changing (a secret cooldown): whoever draws it hands it
	-- to its widget again
	if ns.Bus then ns.Bus.Emit("ABILITY_TOOL_CHECKED") end
end

local function checkSoon()
	if not AbilityBook.active or not (AbilityBook.watched or AbilityBook.alsoCount > 0) then return end
	stats.events = stats.events + 1
	local now = Compat.Now()
	if lastCheck == nil or now - lastCheck >= AbilityBook.CHECK_EVERY then
		recheck()
		return
	end
	if checkWaiting then return end
	checkWaiting = true
	stats.deferred = stats.deferred + 1
	Compat.After(AbilityBook.CHECK_EVERY - (now - lastCheck), function()
		checkWaiting = false
		recheck()
	end)
end

for _, event in ipairs(AbilityBook.REBUILD_EVENTS) do handlers[event] = rebuildSoon end
local function onReady()
	stopChanged()
	checkSoon()
end
for _, event in ipairs(AbilityBook.READY_EVENTS) do handlers[event] = onReady end

local bus = {
	CONFIG_LOADED = function() AbilityBook.Refresh() end,
	CONFIG_CHANGED = function(path)
		if path == AbilityBook.COACH_SETTING or path == AbilityBook.ADVICE_SETTING
			or path == AbilityBook.TACTICS_SETTING then
			AbilityBook.Refresh()
		end
	end,
}
AbilityBook.BUS_EVENTS = { "CONFIG_LOADED", "CONFIG_CHANGED" }

-- PLAYER_LOGIN (Core/Init.lua). Nothing with the switch off (CA-10): no listener, no event, no section.
function AbilityBook.Enable()
	if AbilityBook.enabled or not switchOn() or not ns.Bus then return false end
	AbilityBook.enabled = true
	for _, event in ipairs(AbilityBook.BUS_EVENTS) do ns.Bus.On(event, bus[event]) end
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection("Advice", AbilityBook.DebugLines) end
	AbilityBook.Refresh()
	return true
end
if ns.OnEnable then ns.OnEnable(AbilityBook.Enable) end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, section *Advice* (§9.8): switch, keys, class, rows with their identifiers, the answers of F5 per kind.
-- Row codes, identifiers, counts and fixed words only: never a spell name (CA-09).
---------------------------------------------------------------------------------------------------------------------
-- Whether any identifier of a row exists on this client (F2): "exists", "does not exist" or "not readable".
local function existence(row)
	local readable = false
	for _, id in ipairs(row.ids) do
		local exists = Compat.Spell.Exists(id)
		if exists == true then return "exists" end
		if exists == false then readable = true end
	end
	return readable and "does not exist" or "not readable"
end

local function onOff(v) return v and "on" or "off" end

function AbilityBook.DebugLines()
	local lines = {}
	lines[1] = ("Advice: switch %s · coach %s · advice %s · %s"):format(onOff(switchOn()),
		onOff(ns.Features and ns.Features.On("coach") and setting(AbilityBook.COACH_SETTING)),
		onOff(setting(AbilityBook.ADVICE_SETTING)), AbilityBook.active and "reading" or ("stopped (" ..
		tostring(AbilityBook.why) .. ")"))
	local class = AbilityBook.class
	lines[2] = ("class: %s · capability %s · known tools %d · bank %s"):format(
		class or ("unknown (" .. tostring(AbilityBook.classReason) .. ")"), (Compat.Capability("abilities")),
		AbilityBook.Count(), AbilityBook.BANK == nil and "Player (default)" or tostring(AbilityBook.BANK))
	if AbilityBook.active and class and #AbilityBook.rows == 0 then
		lines[#lines + 1] = "no row for this class: the general advice only"
	end
	for _, entry in ipairs(AbilityBook.rows) do
		local row, tool = entry.row, entry.tool
		local what
		if entry.status == "known" then
			what = "known " .. tostring(tool.id)
			if tool.ready then what = what .. " · " .. tool.ready end
		elseif entry.status == "not-readable" then
			what = "not readable (" .. tostring(entry.reason) .. ")"
		else
			what = existence(row) == "does not exist" and "does not exist" or "not known"
		end
		lines[#lines + 1] = ("%s %s%s%s: %s"):format(row.row, row.kind, row.form and (" " .. row.form) or "",
			row.area and " (area)" or "", what)
	end
	local ready, shown = {}, {}
	for _, list in ipairs({ KINDS, AbilityBook.tactics and TACTIC_KINDS or EMPTY }) do
		for _, kind in ipairs(list) do
			local c = readyStats[kind]
			ready[#ready + 1] = ("%s %d/%d/%d"):format(kind, c.ready, c["not-ready"], c["not-readable"])
			shown[#shown + 1] = kind .. " " .. AbilityBook.shown[kind]
		end
	end
	lines[#lines + 1] = "ready / not ready / not readable: " .. table.concat(ready, ", ")
	lines[#lines + 1] = "shown: " .. table.concat(shown, ", ")
	lines[#lines + 1] = ("rebuilds %d · events %d (deferred %d) · checks %d · changes %d · spell calls %d"):format(
		stats.rebuilds, stats.events, stats.deferred, stats.checks, stats.changes, Compat.Spell.stats.calls)
	return lines
end

if ns.addon then ns.addon.AbilityBook = AbilityBook end
