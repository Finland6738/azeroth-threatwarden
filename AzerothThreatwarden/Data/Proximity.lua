-- Proximity: the hostile mobs near their ESTIMATED aggro radius, out of combat (SPEC-11 §6.1-§6.4, M21.4, issue #207; ADR
-- 0003, 0031). Threatwarden's own. Lua 5.1, no frame, no OnUpdate, nothing saved. Behind the `proximity` switch, which
-- works only with `rangebands` and `vigilwarden` (Features.Proximity). What is shown is Vigilwarden's: the panel (M21.5).
--
-- For each enemy nameplate that counts: its distance BAND (detected, Data/RangeBands.lua: never an exact distance or a
-- position), the radius within which it may attack on sight (ESTIMATED: the classic formula on the two levels, plus the
-- player's correction) and how the two compare (ESTIMATED, so the views say *may*). Only mobs with a nameplate are seen:
-- an empty list is never a promise (VW-04), and no state says that a mob will not pull.
--
--   Which mobs   the plates of the registry (Data/Plates.lua, the consumer "vigil") through the seven questions of the
--                pre-aggro (SPEC-07 §9.4) in the same order, with Compat.CountUnit: existing, not a player's, attackable,
--                hostile (reaction up to 3), alive, not tapped by others, not in combat. An exclusion gives no row; an
--                answer that is secret, nil, failing or missing gives no row either and counts the plate as unreadable.
--   The radius   clamp(20 + mob level - player level, 5, 45) yards, 45 for a level the game does not show (-1), plus
--                `settings.vigil.proximity.offset`, never under 1. A level that cannot be read: unknown, with the reason.
--   The margin   the band's lower bound minus the radius: the worst case of the band.
--   The state    "may" (margin up to 0), "careful" (under CAREFUL), "far"; one step lower for a mob of low level for the
--                player (green or grey), one higher for an elite or a boss (both: none). "unknown" without a band or a
--                radius, with no step.
--
--   The rest guard  (SPEC-11 §8, RG, M21.7) while the player is away from the keyboard, or has stood still for REST.still
--                    seconds, *careful* counts as *may* (*far* and *unknown* stay); never in combat, as a ghost, or in a
--                    resting place unless the player chose it. Armed by the module's part (SetGuard)
--   The ghost        (SPEC-11 §9, GH, M21.7) as a ghost the reading works alone too and asks no *attackable*, *tapped* or
--                    *in combat* question (a ghost may be told *no* to the first; a fighting mob may be free when the
--                    player is back): the rows are not shown (Rows() is empty), only Ghost() says what may be near
--
--   Proximity.Want(id, on)   a consumer turns the reading on or off; with none there is no game event, tick or reading
--   Proximity.SetGuard(on)   arms the rest guard; Proximity.Guard() says whether it is on now
--   Proximity.Ghost()        the line of a ghost: "may", "unknown", "none", "plates-off", or nil (not a ghost, or nothing
--                            to say yet). Proximity.AsGhost() says whether the data read as for a ghost
--   Proximity.Stealthed()    the character is stealthed, as of the last step
--   Proximity.Rows()         the rows in order (one list, reused: use the count, the places after it are false), count
--   Proximity.Reason()       why nothing is read: "off", "combat", "ghost" (a ghost with the ghost line off), "solo",
--                            "plates-off", "missing"; nil while it reads
--   Proximity.Unreadable()   plates whose questions could not be answered: they may be enemies, and they have no row
--   Proximity.Complete()     every plate seen was read once: before that an empty list says nothing at all
--   Proximity.Resting()      in a city or an inn, as of the last step (a change is said by PROXIMITY_UPDATED)
--
-- A row (one per token, made the first time its plate is counted and reused after that): { unit, state, judged (before the guard), base, lo, hi, why, spells, items, interacts,
-- radius, radiusWhy, margin, level, own, diff, classification, boss, at }. A field without a value is false, never nil. `why`
-- is the reason of the band ("secret", "missing", "no-answer", "combat", "off", and "stale" for a row not read again in STALE seconds), `level` is
-- -1 for "??", `diff` the difficulty ("purple", "red", "orange", "yellow", "green", "grey"). Never a name or a GUID: the view asks
-- the name with the token when it draws.
--
-- Order: "may", "careful", "far", "unknown"; then the smallest margin; then the plate's number.
--
-- The step (RATE a second) reads at most BANDS plates: the new ones, those not read for a whole turn (a turn of 40 plates
-- lasts 1 s, so no storm of events makes a row stale), those an event marked, then in turn. The events of the registry only
-- mark; PLATE_REMOVED takes the row away at once. The first step only opens the registry (its sweep is the cost of that
-- step). Out of combat only: COMBAT_STARTED stops everything and empties the list (PX-01).
--
-- The mark of a nameplate (SPEC-11 §7, M21.6, issue #208): at most ONE mob, the one of the first row when it says "may" or
-- "careful"; between two mobs of the same state the mark changes hands only HOLD seconds after its last change of hands, a
-- worse state takes it at once. Never in combat, never as a ghost. Proximity.Marked() -> its token and state, or nil.
--
-- Bus: PROXIMITY_UPDATED(count, worst, reason), at most once a step and only when something a view shows has changed; a
-- stop says so at once. VIGIL_MARK_CHANGED(unit, state), "careful" or "may" (nil, nil: no mark), only when it changes.
-- Game events, only with a consumer: GROUP_ROSTER_UPDATE, PLAYER_ENTERING_WORLD.
-- What the client answers is [probe P19]; the cost with many plates is [probe P10].
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Proximity = {}
ns.Proximity, ns.modules.Proximity = Proximity, Proximity

local Compat = ns.Compat
local Unit, Ask = Compat.Unit, Compat.CountUnit
local type, ipairs, pairs, pcall, tostring = type, ipairs, pairs, pcall, tostring

-- The constants of SPEC-11 §6.4, one place each (SPEC-09 Q128, Q129, Q132).
Proximity.RATE = 5        -- steps a second
Proximity.BANDS = 8       -- plates read, and bands asked, in one step
Proximity.PLATES = 40     -- nameplate1 .. nameplate40
Proximity.HOSTILE = 3     -- the highest reaction that counts (4 is neutral: it does not attack on sight)
Proximity.CAREFUL = 5     -- yards: a smaller margin is "careful"
Proximity.HOLD = 1        -- seconds the mark keeps its mob before another of the same state takes it
Proximity.STALE = 1.5     -- seconds: an older row is unknown
Proximity.RADIUS = { base = 20, min = 5, max = 45, unknown = 45, least = 1 }
Proximity.STEPS = { low = -1, elite = 1 }
Proximity.DIFFICULTY = { purple = 7, red = 5, orange = 3, low = -3 }   -- mob level - player level
Proximity.ROWS = 5        -- rows of the panel (SPEC-11 §6.5)
Proximity.REST = { still = 10, sound = 5 }   -- seconds (SPEC-11 §8, SPEC-09 Q138, Q131)
Proximity.GHOST = 5       -- yards: the line of a ghost says "may" up to this margin (SPEC-11 §9)
Proximity.SOUND = { mob = 8, any = 3 }   -- seconds between two sounds, of one plate and in all (§6.7)

Proximity.STATES = { "may", "careful", "far", "unknown" }
Proximity.EXCLUDED = { "player", "friendly", "neutral", "dead", "tapped", "combat" }
Proximity.UNREADABLE = { "secret", "no-answer", "missing" }
Proximity.EVENTS = { "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_DEAD", "PLAYER_ALIVE",
	"PLAYER_UNGHOST" }
Proximity.SETTINGS = "account.settings.vigil.proximity"
Proximity.REST_SETTINGS = "account.settings.vigil.rest"
Proximity.TICK = "proximity"     -- the name of its tick in Core/Scheduler.lua
Proximity.CONSUMER = "vigil"     -- its name in the plate registry

Proximity.enabled = false      -- the Bus listeners are there (switches on, PLAYER_LOGIN)
Proximity.active = false       -- the tick runs
Proximity.inCombat = false
Proximity.solo = false         -- settings.vigil.proximity.solo
Proximity.offset = 0           -- settings.vigil.proximity.offset
Proximity.ghostLine = true     -- settings.vigil.proximity.ghost
Proximity.inns = false         -- settings.vigil.rest.inns
Proximity.consumers = {}       -- id -> true
Proximity.registered = {}      -- game event -> true while registered
Proximity.stats = { steps = 0, reads = 0, bands = 0, marked = 0, stale = 0, emitted = 0, made = 0 }   -- made: rows
local stats = Proximity.stats

local RANK = { may = 1, careful = 2, far = 3, unknown = 4 }
local MARKED = { may = true, careful = true }   -- the states a mob can be marked with
local LADDER = { "far", "careful", "may" }
local ELITE = { elite = true, rareelite = true, worldboss = true }
local UNREADABLE_WORD = { secret = true, ["no-answer"] = true, missing = true }

-- One place per token, made once; false for nothing, never nil: a reused table is not rehashed (see Data/Plates.lua).
local TOKENS, INDEX = {}, {}
local rowOf = {}               -- index -> its row, made the first time the plate is counted (rowFor below)
local seen = {}                -- index -> the registry has the plate
local outcome = {}             -- index -> "counted", an exclusion, an unreadable reason; false: not read yet, or gone
local unread = {}              -- index -> seen and never read
local marked = {}              -- index -> something of it changed since the last read
local readAt = {}              -- index -> Compat.Now() of the last read
local readIn = {}              -- index -> the step that read it
local rows, count = {}, 0      -- the rows in order; after `count` only false
for i = 1, Proximity.PLATES do
	seen[i], outcome[i], unread[i], marked[i], rows[i] = false, false, false, false, false
	readAt[i], readIn[i] = 0, 0
end

local reason = "off"           -- why nothing is read
local opened = false           -- the registry was asked for, its plates are known
local registryDown = false     -- the registry could not run
local changed = false          -- something a view shows changed since the last PROXIMITY_UPDATED
local unreadable, complete = 0, false
local cursor = 0               -- the last plate read in turn
local own, trivial = false, false     -- the player's level; how many levels below it a mob still gives a reward
local resting = false          -- in a city or an inn (the panel hides there while it has no row)
local fighting = false         -- the player's own combat flag, as of the last step (it may come before COMBAT_STARTED)
local markUnit, markState = nil, nil   -- the mark: its token and state
local markAt = 0               -- when it last changed hands
local armed = false            -- the module's part *rest* asked for the guard
local guard = false            -- the guard is on
local stillSince = false       -- Compat.Now() since the player has not moved
local asGhost = false          -- the player is a ghost: the plates are read for the ghost line only
local ghost = nil              -- what Ghost() says
local everComplete = false     -- the reading for a ghost has been complete once
local stealthed = false        -- as of the last step
local NONE = {}                -- the rows of a ghost: none
for i = 1, Proximity.PLATES do NONE[i] = false end

local function switchOn() return ns.Features ~= nil and ns.Features.Proximity() end
Proximity.On = switchOn

local function newRow(unit)
	return { unit = unit, state = "unknown", judged = "unknown", base = "unknown", lo = false, hi = false, why = false,
		spells = 0, items = 0, interacts = 0, radius = false, radiusWhy = false, margin = false, level = false, own = false,
		diff = false,
		classification = false, boss = false, at = 0 }
end

-- The row of plate `i`, made the first time it is counted and kept for every mob that plate shows after it: a row weighs
-- about 1.4 KB, and the 40 of them made at the login weighed 58 KB with the setting off, which is its default (the memory
-- after loading, SPEC-08 §8, M25.2). Only the first reading of a plate makes one, never a step after the warm-up.
local function rowFor(i)
	local row = rowOf[i]
	if not row then
		row = newRow(TOKENS[i])
		rowOf[i] = row
		stats.made = stats.made + 1
	end
	return row
end

---------------------------------------------------------------------------------------------------------------------
-- The estimate: pure (SPEC-11 §6.2, §6.3)
---------------------------------------------------------------------------------------------------------------------
-- The estimated aggro radius in yards. `level` -1: the game does not show it.
function Proximity.Radius(level, playerLevel, offset)
	local R = Proximity.RADIUS
	local yards = R.unknown
	if level ~= -1 then
		yards = R.base + level - playerLevel
		if yards < R.min then yards = R.min elseif yards > R.max then yards = R.max end
	end
	yards = yards + offset
	return yards < R.least and R.least or yards
end

-- The difficulty of a level for the player: purple for "??" and 7 levels above or more, red for 5 and 6 (fix `level-colours`,
-- SPEC-11 §6.3), as WoW colours a name. `range`: the levels below the player's that still give a reward, false when
-- the game did not say (then a low mob is green).
function Proximity.Difficulty(level, playerLevel, range)
	local D = Proximity.DIFFICULTY
	if level == -1 then return "purple" end
	local d = level - playerLevel
	if d >= D.purple then return "purple" end
	if d >= D.red then return "red" end
	if d >= D.orange then return "orange" end
	if d > D.low then return "yellow" end
	if range and -d > range then return "grey" end
	return "green"
end

-- The state before the steps, and after them.
function Proximity.Judge(margin, low, elite)
	local at = margin <= 0 and 3 or (margin < Proximity.CAREFUL and 2 or 1)
	local stepped = at + (low and Proximity.STEPS.low or 0) + (elite and Proximity.STEPS.elite or 0)
	if stepped < 1 then stepped = 1 elseif stepped > 3 then stepped = 3 end
	return LADDER[at], LADDER[stepped]
end

---------------------------------------------------------------------------------------------------------------------
-- One plate
---------------------------------------------------------------------------------------------------------------------
-- Compat's reasons as the band names them: nil, an error or no unit are no answer.
local function reasonOf(why)
	if why == "secret" or why == "missing" then return why end
	return "no-answer"
end

-- The seven questions (SPEC-07 §9.4): "counted", an exclusion, an unreadable reason, or false for a unit that is gone.
-- The first exclusion, or the first answer that is not there, decides; a player by either answer of question 2 wins. For a
-- ghost (GH-02) *attackable*, *tapped* and *in combat* are not asked: a *no* to the first would empty the list and the
-- line would say nobody is near.
local function decide(unit, forGhost)
	local v, why = Ask.Exists(unit)
	if why then return reasonOf(why) end
	if not v then return false end
	local other
	v, why = Ask.IsPlayer(unit)
	if v then return "player" end
	v, other = Ask.PlayerControlled(unit)
	if v then return "player" end
	if why or other then return reasonOf(why or other) end
	if not forGhost then
		v, why = Ask.CanAttack("player", unit)
		if why then return reasonOf(why) end
		if not v then return "friendly" end
	end
	v, why = Ask.Reaction(unit, "player")
	if why then return reasonOf(why) end
	if v > Proximity.HOSTILE then return "neutral" end
	v, why = Ask.IsDead(unit)
	if why then return reasonOf(why) end
	if v then return "dead" end
	if forGhost then return "counted" end
	v, why = Ask.IsTapDenied(unit)
	if why then return reasonOf(why) end
	if v then return "tapped" end
	v, why = Ask.AffectingCombat(unit)
	if why then return reasonOf(why) end
	if v then return "combat" end
	return "counted"
end

local function put(row, key, value)
	if row[key] ~= value then
		row[key] = value
		changed = true
	end
end

-- A level: 1 or more, or -1 for "??"; false and the reason otherwise (0 is the answer about nobody).
local function levelOf(unit)
	local level, why = Unit.Level(unit)
	if why then return false, reasonOf(why) end
	if level == 0 then return false, "no-answer" end
	return level, false
end

local ownWhy = false
local function readPlayer()
	own, ownWhy = levelOf("player")
	if own == -1 then own, ownWhy = false, "no-answer" end
	trivial = Compat.Player.TrivialRange() or false
end

-- The state the guard makes of a judged one (RG-03): only *careful* changes.
local function guarded(state)
	if guard and state == "careful" then return "may" end
	return state
end

local function fill(row, now)
	local unit = row.unit
	local lo, hi, why = ns.RangeBands.Band(unit)
	local used = ns.RangeBands.last
	stats.bands = stats.bands + 1
	put(row, "spells", used.spell)
	put(row, "items", used.item)
	put(row, "interacts", used.interact)
	put(row, "lo", lo or false)
	put(row, "hi", hi or false)
	put(row, "why", why or false)
	local level, levelWhy = levelOf(unit)
	if level and level ~= -1 and not own then levelWhy = ownWhy end
	local radius, diff = false, false
	if not levelWhy then
		radius = Proximity.Radius(level, own, Proximity.offset)
		diff = Proximity.Difficulty(level, own, trivial)
	end
	local classification = Unit.Classification(unit) or false
	local boss = Unit.IsBossMob(unit) == true
	put(row, "level", level)
	put(row, "own", own)
	put(row, "radius", radius)
	put(row, "radiusWhy", levelWhy)
	put(row, "diff", diff)
	put(row, "classification", classification)
	put(row, "boss", boss)
	local margin, base, state = false, "unknown", "unknown"
	if lo and radius then
		margin = lo - radius
		base, state = Proximity.Judge(margin, diff == "green" or diff == "grey", boss or ELITE[classification])
	end
	put(row, "margin", margin)
	put(row, "base", base)
	put(row, "judged", state)
	put(row, "state", guarded(state))
	row.at = now
end

-- Takes the row of a plate out of the list, the others keep their order.
local function unlist(i)
	local row = rowOf[i]
	for k = 1, count do
		if rows[k] == row then
			for j = k, count - 1 do rows[j] = rows[j + 1] end
			rows[count] = false
			count = count - 1
			changed = true
			return
		end
	end
end

local function read(i, now)
	local before = outcome[i]
	unread[i], marked[i] = false, false   -- before the band: RANGE_BOOK_CHANGED, from inside it, marks again
	readAt[i], readIn[i] = now, stats.steps
	stats.reads = stats.reads + 1
	local word = decide(TOKENS[i], asGhost)
	outcome[i] = word
	if word == "counted" then
		local row = rowFor(i)
		fill(row, now)
		if before ~= "counted" then
			count = count + 1
			rows[count] = row
			changed = true
		end
	elseif before == "counted" then
		unlist(i)
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The list
---------------------------------------------------------------------------------------------------------------------
local function before(a, b)
	local ra, rb = RANK[a.state], RANK[b.state]
	if ra ~= rb then return ra < rb end
	if a.margin and b.margin and a.margin ~= b.margin then return a.margin < b.margin end
	return INDEX[a.unit] < INDEX[b.unit]
end

-- An insertion sort: the list is almost in order, so it costs about one comparison a row.
local function sort()
	for k = 2, count do
		local row, j = rows[k], k - 1
		while j >= 1 and before(row, rows[j]) do
			rows[j + 1] = rows[j]
			j = j - 1
		end
		rows[j + 1] = row
	end
end

-- A row not read again in time is unknown: its band is of another moment.
local function expire(now)
	for k = 1, count do
		local row = rows[k]
		if now - row.at > Proximity.STALE and row.why ~= "stale" then
			stats.stale = stats.stale + 1
			put(row, "why", "stale")
			put(row, "lo", false)
			put(row, "hi", false)
			put(row, "spells", 0)
			put(row, "items", 0)
			put(row, "interacts", 0)
			put(row, "margin", false)
			put(row, "base", "unknown")
			put(row, "judged", "unknown")
			put(row, "state", "unknown")
		end
	end
end

-- Says the mark, only when it changes.
local function say(unit, state)
	if unit == markUnit and state == markState then return end
	markUnit, markState = unit, state
	if ns.Bus then ns.Bus.Emit("VIGIL_MARK_CHANGED", unit, state) end
end

-- The mark of the rows as they are: the first of them is the worst (they are sorted). `now` is read only with a row.
local function remark(now)
	local top = count > 0 and rows[1] or nil
	local none = not top or not MARKED[top.state] or fighting or asGhost
	if none or Compat.Player.Ghost() == true then return say(nil, nil) end
	local unit, state = top.unit, top.state
	if markUnit and markUnit ~= unit then
		local i = INDEX[markUnit]
		-- the marked mob is still there and as bad as the new one: it keeps the mark for HOLD seconds
		if outcome[i] == "counted" and rowOf[i].state == state and now - markAt < Proximity.HOLD then
			return say(markUnit, state)
		end
	end
	if unit ~= markUnit then markAt = now end
	say(unit, state)
end

-- What the line of a ghost says (GH-01), from the rows as they are. "may" as soon as one mob may reach the spot; "none"
-- only with every plate read, none unreadable and every mob's distance and radius known.
local function ghostWord()
	if not asGhost then return nil end
	if reason == "plates-off" then return "plates-off" end
	if reason ~= nil or not opened then return nil end
	local missing = unreadable > 0
	for k = 1, count do
		local margin = rows[k].margin
		if margin then
			if margin <= Proximity.GHOST then return "may" end
		else
			missing = true
		end
	end
	if not complete then return everComplete and "unknown" or nil end
	everComplete = true
	return missing and "unknown" or "none"
end

local function publish(now)
	local n, all = 0, opened
	for i = 1, Proximity.PLATES do
		if UNREADABLE_WORD[outcome[i]] then n = n + 1 end
		if unread[i] then all = false end
	end
	if n ~= unreadable or all ~= complete then
		unreadable, complete, changed = n, all, true
	end
	local word = ghostWord()
	if word ~= ghost then ghost, changed = word, true end
	local said = changed
	if said then
		changed = false
		sort()
		stats.emitted = stats.emitted + 1
		if ns.Bus then
			local shown = asGhost and 0 or count
			ns.Bus.Emit("PROXIMITY_UPDATED", shown, shown > 0 and rows[1].state or nil, reason)
		end
	end
	remark(now)   -- at every step: a held mark passes on when its time is up, without a change of the rows
	return said
end

local function setReason(why)
	if reason ~= why then reason, changed = why, true end
end

local function emptyList()
	for k = 1, count do rows[k] = false end
	if count > 0 then changed = true end
	count = 0
	for i = 1, Proximity.PLATES do
		outcome[i], marked[i] = false, false
		unread[i] = seen[i]
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The rest guard (SPEC-11 §8, RG-01, RG-02)
---------------------------------------------------------------------------------------------------------------------
-- Away from the keyboard, or not moving for REST.still seconds at every step; an answer that is not there turns nothing
-- on. Never in a resting place unless chosen (the player's standing there counts, so leaving one needs no new wait).
local function guardNow(now)
	if not armed or fighting or asGhost then
		stillSince = false
		return false
	end
	if Compat.Player.Moving() == false then stillSince = stillSince or now else stillSince = false end
	if resting and not Proximity.inns then return false end
	if Compat.Player.AFK() == true then return true end
	return stillSince ~= false and now - stillSince >= Proximity.REST.still - 1e-9
end

-- Turns the guard on or off and puts the rows right, those not read this step too.
local function setGuard(on)
	if on == guard then return end
	guard, changed = on, true
	for k = 1, count do put(rows[k], "state", guarded(rows[k].judged)) end
end

---------------------------------------------------------------------------------------------------------------------
-- The step
---------------------------------------------------------------------------------------------------------------------
local function see(i)
	seen[i], unread[i] = true, true
end

local function seeEntry(entry)   -- Plates.Each's function, made once
	local i = INDEX[entry.unit]
	if i then see(i) end
end

-- The first step: the registry (its sweep reads every plate on screen) and nothing else.
local function open()
	local P = ns.Plates
	if not (P and P.Want(Proximity.CONSUMER, true)) then
		registryDown = true
		Proximity.Refresh()
		return
	end
	P.Each(seeEntry)   -- also the plates another consumer already had, for which no PLATE_ADDED comes
	opened = true
end

-- Reads the plates with `flag` (nil: those not read for a turn), from the one after the cursor, up to the step's limit.
local function readThose(flag, left, now, age)
	local step, n = stats.steps, Proximity.PLATES
	local i = cursor
	for _ = 1, n do
		if left <= 0 then return 0 end
		i = i % n + 1
		if seen[i] and readIn[i] ~= step and ((flag and flag[i]) or (not flag and now - readAt[i] >= age)) then
			read(i, now)
			left = left - 1
			if age == 0 then cursor = i end
		end
	end
	return left
end

function Proximity.Step()
	if not Proximity.active then return false end
	local now = Compat.Now() or 0
	stats.steps = stats.steps + 1
	if not opened then
		resting = Compat.Player.Resting() == true
		open()
		if Proximity.active then publish(now) end
		return true
	end
	if (Compat.Player.Ghost() == true) ~= asGhost then
		Proximity.Refresh()   -- it dies or comes back: the gate and the questions change
		if not Proximity.active then return true end
	end
	local rest = Compat.Player.Resting() == true
	if rest ~= resting then resting, changed = rest, true end
	local hidden = Compat.Player.Stealthed() == true
	if hidden ~= stealthed then stealthed, changed = hidden, true end
	-- the player's own flag may come before COMBAT_STARTED: nothing is read, and what is there grows old
	fighting = Unit.AffectingCombat("player") == true
	local platesOff = not fighting and Compat.EnemyPlatesShown() == false
	setGuard(not platesOff and guardNow(now))
	if not fighting then
		if platesOff then
			if reason == nil then emptyList() end
			setReason("plates-off")
		else
			setReason(nil)
			readPlayer()
			local left = readThose(unread, Proximity.BANDS, now)
			left = readThose(nil, left, now, Proximity.PLATES / Proximity.BANDS / Proximity.RATE - 0.01)
			left = readThose(marked, left, now)
			readThose(nil, left, now, 0)
		end
	end
	expire(now)
	publish(now)
	return true
end

---------------------------------------------------------------------------------------------------------------------
-- When it reads (PX-01)
---------------------------------------------------------------------------------------------------------------------
local function readSettings()
	local Config = ns.Config
	local defaults = Config.VIGIL_DEFAULTS.proximity
	local solo, offset = Config:Get(Proximity.SETTINGS .. ".solo"), Config:Get(Proximity.SETTINGS .. ".offset")
	local line = Config:Get(Proximity.SETTINGS .. ".ghost")
	if line == nil then line = defaults.ghost end
	Proximity.solo = solo == true
	Proximity.offset = type(offset) == "number" and offset or defaults.offset
	Proximity.ghostLine = line == true
	Proximity.inns = Config:Get(Proximity.REST_SETTINGS .. ".inns") == true
end

-- Why it does not read now, or nil. "plates-off" is the step's: the game's setting may change at any time.
local function gate()
	if not switchOn() or next(Proximity.consumers) == nil then return "off" end
	if Proximity.inCombat then return "combat" end
	if asGhost and not Proximity.ghostLine then return "ghost" end
	-- the line of a ghost works alone too (GH-01)
	if not asGhost and not Proximity.solo and Compat.Group.InGroup() ~= true then
		local kind = Compat.InstanceType()
		if kind == nil or kind == "none" then return "solo" end
	end
	if registryDown or Compat.Capability("preAggro") == "missing" or Compat.Capability("ranges") == "missing" then
		return "missing"   -- an API of question 3, 4 or 7, every range question, or the registry itself
	end
	return nil
end

local function onEvent() Proximity.Refresh() end
Proximity.OnEvent = onEvent

local function setEvents(on)
	if on and not Proximity.RegisterEvent then
		local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
		if not AceEvent then return end
		AceEvent:Embed(Proximity)
	end
	for _, event in ipairs(Proximity.EVENTS) do
		if on and not Proximity.registered[event] then
			if pcall(Proximity.RegisterEvent, Proximity, event, onEvent) then Proximity.registered[event] = true end
		elseif not on and Proximity.registered[event] then
			pcall(Proximity.UnregisterEvent, Proximity, event)
			Proximity.registered[event] = nil
		end
	end
end

-- Matches the reading with the switches, the consumers, the combat and the place; it reads no unit (the steps do).
-- Returns whether it reads.
function Proximity.Refresh()
	if not Proximity.enabled then return false end
	local dead = switchOn() and next(Proximity.consumers) ~= nil and Compat.Player.Ghost() == true
	if dead ~= asGhost then
		-- every plate is judged again: the questions of a ghost are not those of a living player
		asGhost, everComplete, changed = dead, false, true
		setGuard(false)
		if Proximity.active then emptyList() end
	end
	local why = gate()
	setEvents(why ~= "off")
	if why == nil then
		if not Proximity.active then
			Proximity.active, opened, cursor = true, false, 0
			setReason(nil)   -- said by the first step
			ns.Scheduler.Start(Proximity.TICK, Proximity.RATE, Proximity.Step)
		end
		return true
	end
	if Proximity.active then
		Proximity.active, opened = false, false
		ns.Scheduler.Stop(Proximity.TICK)
		if ns.Plates and ns.Plates.Wanted(Proximity.CONSUMER) then ns.Plates.Want(Proximity.CONSUMER, false) end
		for i = 1, Proximity.PLATES do seen[i] = false end
		emptyList()
		fighting, stillSince, everComplete = false, false, false
	end
	setGuard(false)
	setReason(why)
	publish()
	return false
end

function Proximity.Want(id, on)
	if type(id) ~= "string" or Compat.IsSecret(id) then return false end
	Proximity.consumers[id] = on and true or nil
	registryDown = false
	return Proximity.Refresh()
end

function Proximity.Rows()
	if asGhost then return NONE, 0 end   -- GH-01: no row, sound, mark or click for a ghost
	return rows, count
end
function Proximity.Ghost() return ghost end
function Proximity.AsGhost() return asGhost end
function Proximity.Stealthed() return stealthed end
function Proximity.Guard() return guard end
-- The next step turns it on or off (nothing is drawn inside the change of a setting, SPEC-11 §13.3).
function Proximity.SetGuard(on)
	armed = on == true
	if not armed then stillSince = false end
end
function Proximity.Reason() return reason end
function Proximity.Unreadable() return unreadable end
function Proximity.Complete() return complete end
function Proximity.Resting() return resting end
function Proximity.Marked() return markUnit, markState end

local function mark(i)
	if seen[i] and not marked[i] then
		marked[i] = true
		stats.marked = stats.marked + 1
	end
end

local bus = {
	COMBAT_STARTED = function()
		Proximity.inCombat = true
		Proximity.Refresh()
	end,
	COMBAT_ENDED = function()
		Proximity.inCombat = false
		Proximity.Refresh()
	end,
	PLATE_ADDED = function(unit)
		local i = opened and INDEX[unit]
		if i then see(i) end
	end,
	PLATE_REMOVED = function(unit)
		local i = opened and INDEX[unit]
		if not i then return end
		seen[i], unread[i], marked[i] = false, false, false
		if outcome[i] == "counted" then unlist(i) end
		outcome[i] = false
		-- at once, not at the next step: the token may serve another mob before it
		if markUnit == unit then say(nil, nil) end
	end,
	PLATE_CHANGED = function(unit)
		local i = opened and INDEX[unit]
		if i then mark(i) end
	end,
	RANGE_BOOK_CHANGED = function()   -- it may come from inside a band: only mark
		if not opened then return end
		for i = 1, Proximity.PLATES do mark(i) end
	end,
	CONFIG_LOADED = function()
		readSettings()
		Proximity.Refresh()
	end,
	CONFIG_CHANGED = function(path)
		if path == Proximity.SETTINGS .. ".solo" or path == Proximity.SETTINGS .. ".ghost" then
			readSettings()
			Proximity.Refresh()
		elseif path == Proximity.SETTINGS .. ".offset" or path == Proximity.REST_SETTINGS .. ".inns" then
			readSettings()   -- taken at the next step or read
		end
	end,
}
Proximity.BUS_EVENTS = { "COMBAT_STARTED", "COMBAT_ENDED", "PLATE_ADDED", "PLATE_REMOVED", "PLATE_CHANGED",
	"RANGE_BOOK_CHANGED", "CONFIG_LOADED", "CONFIG_CHANGED" }

-- PLAYER_LOGIN (Core/Init.lua). Nothing with a switch off: no listener, no event, no section.
function Proximity.Enable()
	if Proximity.enabled or not switchOn() or not (ns.Bus and ns.Plates and ns.RangeBands) then return false end
	for i = 1, Proximity.PLATES do
		TOKENS[i] = ns.Plates.TOKEN_LIST[i]
		INDEX[TOKENS[i]] = i
	end
	Proximity.enabled = true
	for _, event in ipairs(Proximity.BUS_EVENTS) do ns.Bus.On(event, bus[event]) end
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection("Proximity", Proximity.DebugLines) end
	Proximity.inCombat = (ns.addon and ns.addon.inCombat == true) or Unit.AffectingCombat("player") == true
	readSettings()
	Proximity.Refresh()
	return true
end
if ns.OnEnable then ns.OnEnable(Proximity.Enable) end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, section *Proximity*: numbers and fixed words, never a name or a token
---------------------------------------------------------------------------------------------------------------------
local function tally(words)
	local parts = {}
	for k, word in ipairs(words) do
		local n = 0
		for i = 1, Proximity.PLATES do
			if outcome[i] == word then n = n + 1 end
		end
		parts[k] = word .. " " .. n
	end
	return table.concat(parts, ", ")
end

function Proximity.DebugLines()
	local plates, ids, states, n = 0, {}, {}, { may = 0, careful = 0, far = 0, unknown = 0 }
	for i = 1, Proximity.PLATES do
		if seen[i] then plates = plates + 1 end
	end
	for id in pairs(Proximity.consumers) do ids[#ids + 1] = id end
	table.sort(ids)
	for k = 1, count do n[rows[k].state] = n[rows[k].state] + 1 end
	for k, word in ipairs(Proximity.STATES) do states[k] = word .. " " .. n[word] end
	return {
		("Proximity: %s · consumers %s"):format(reason and "stopped (" .. reason .. ")" or "on · reading",
			#ids > 0 and table.concat(ids, ", ") or "none"),
		("plates %d · rows %d (%s) · unreadable %d (%s)%s"):format(plates, count, table.concat(states, ", "), unreadable,
			tally(Proximity.UNREADABLE), complete and "" or " · not every plate read yet"),
		"excluded: " .. tally(Proximity.EXCLUDED),
		("level %s · reward range %s · radius correction %+d yd · also alone %s"):format(tostring(own or "unknown"),
			tostring(trivial or "unknown"), Proximity.offset, Proximity.solo and "yes" or "no"),
		("steps %d · reads %d · bands %d · marked %d · stale %d · updates %d · plate mark %s"):format(stats.steps,
			stats.reads, stats.bands, stats.marked, stats.stale, stats.emitted, markState or "none"),
		("rest guard %s · ghost %s"):format(guard and "on" or "off",
			asGhost and (ghost or "reading") or "no"),
	}
end

if ns.addon then ns.addon.Proximity = Proximity end
