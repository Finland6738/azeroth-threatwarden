-- LevelColour: the colour of a mob's level number, as WoW gives it to a name (fix `level-colours`, SPEC-11 §6.3, SPEC-10
-- §7.1). Lua 5.1; Threatwarden's own. The classic scale is Proximity.Difficulty (pure): grey and green for a level below
-- the player's (the limit, `UnitQuestTrivialLevelRange`, is the game's), yellow for the same, orange +3 and +4, red +5 and
-- +6, purple +7 and more and "??". The plates' level text and Vigilwarden's panel use it (the panel through the rows of
-- Proximity); it works with Vigilwarden unticked and with the `proximity` switch off: it reads two numbers and nothing else.
--
-- The player's level and the limit are read once per change, never per plate: when the plates turn on, at
-- ENTERING_WORLD and at PLAYER_LEVEL_CHANGED (its second argument is the new level: `UnitLevel` may still say the old
-- one; PLAYER_LEVEL_UP, which the Coach's ability book listens to, is not needed). A change is said on the Bus, LEVEL_COLOURS_CHANGED(), and the plates
-- colour their numbers again. Unknown stays unknown: a level that cannot be read has no colour (the caller shows no
-- number); when the player's own level cannot be read the number keeps `text-2`, except "??", which is purple; when the
-- limit cannot be read a low mob is green.
local _, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local LevelColour = {}
ns.LevelColour, ns.modules.LevelColour = LevelColour, LevelColour

local Compat = ns.Compat
local type = type

LevelColour.TOKENS = { purple = "diff-purple", red = "diff-red", orange = "diff-orange", yellow = "diff-yellow",
	green = "diff-green", grey = "diff-grey" }
LevelColour.FALLBACK = "text-2"   -- the number when the player's own level cannot be read
LevelColour.EVENTS = { "PLAYER_LEVEL_CHANGED" }   -- (oldLevel, newLevel, real): every change of the level, a level up too

LevelColour.stats = { reads = 0, changes = 0 }
local stats = LevelColour.stats

local own, trivial = false, false   -- the player's level; how many levels below it a mob still gives a reward
local tokens = {}                   -- level -> its token, for this `own` and `trivial` (forgotten when either changes)
local asked = false                 -- read once at least
local events = nil

-- Reads the player's level (`given`: the new level the game event brought, when it is a number) and the limit. Returns
-- true when either changed, and says so on the Bus.
local function read(given)
	asked = true
	stats.reads = stats.reads + 1
	local level = given
	if type(level) ~= "number" or Compat.IsSecret(level) or level < 1 or level > 1000 or level ~= level then
		level = Compat.Unit.Level("player")
		if type(level) ~= "number" or level < 1 then level = false end
	end
	local range = Compat.Player.TrivialRange() or false
	if level == own and range == trivial then return false end
	own, trivial = level, range
	for key in pairs(tokens) do tokens[key] = nil end
	stats.changes = stats.changes + 1
	if ns.Bus then ns.Bus.Emit("LEVEL_COLOURS_CHANGED") end
	return true
end
LevelColour.Read = read

-- The token of the colour of `level` (a whole number, -1 for "??"): `diff-…`, or "text-2" when the player's own level is
-- not known. The caller shows no number at all for a level it could not read.
function LevelColour.Token(level)
	local token = tokens[level]
	if token then return token end
	if not asked then read() end
	if level == -1 then
		token = LevelColour.TOKENS.purple
	elseif not own then
		return LevelColour.FALLBACK   -- not kept: the player's level may come
	else
		token = LevelColour.TOKENS[ns.Proximity.Difficulty(level, own, trivial)] or LevelColour.FALLBACK
	end
	tokens[level] = token
	return token
end

-- What it knows now: the player's level and the limit (false when unknown). For /atw debug and the tests.
function LevelColour.State() return own, trivial end

local function onEvent(_, _, newLevel)
	read(newLevel)
end

local function onWorld() read() end

local function embed()
	if events then return true end
	local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
	if not AceEvent then return false end
	events = {}
	AceEvent:Embed(events)
	return true
end

-- A consumer (the plates) wants the colours: the two game events and ENTERING_WORLD are listened to only while one does
-- (a part that is off has no listener, SPEC-01 §8.2).
LevelColour.consumers = {}
local listening = false
function LevelColour.Want(id, on)
	LevelColour.consumers[id] = on and true or nil
	local want = next(LevelColour.consumers) ~= nil
	if want == listening or not embed() then return end
	listening = want
	for _, event in ipairs(LevelColour.EVENTS) do
		if want then pcall(events.RegisterEvent, events, event, onEvent) else pcall(events.UnregisterEvent, events, event) end
	end
	if want then ns.Bus.On("ENTERING_WORLD", onWorld) else ns.Bus.Off("ENTERING_WORLD", onWorld) end
	if want then read() end   -- the numbers may have changed while nobody listened
end
