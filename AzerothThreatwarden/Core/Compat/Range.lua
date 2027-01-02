-- Compat, the range questions, the threat read and the buttons that target a mob (SPEC-11 §2, §10, SPEC-01 §8.3). The
-- last part of Core/Compat.lua (ADR 0045): it removes the private table of the parts.
local _, ns = ...
local Compat, P = ns.Compat, ns.CompatParts

local type, pcall = type, pcall
local Resolve, IsSecret, plainString, plainNumber, unitArg, one, whole, Spell, spellArg, lockdown, field =
	P.Resolve, P.IsSecret, P.plainString, P.plainNumber, P.unitArg, P.one, P.whole, P.Spell, P.spellArg,
	P.lockdown, P.field

---------------------------------------------------------------------------------------------------------------------
-- The range questions (M21.3, SPEC-11 §2.1, §2.6; RB-01, RB-04, RB-05, RB-10, RB-11; ADR 0031). Used by
-- Data/RangeBands.lua only, and only while the `rangebands` switch is on (RB-09).
---------------------------------------------------------------------------------------------------------------------
-- Each question answers true (in range), false (out of range), or nil and why: only a readable boolean is an answer
-- (RB-11). nil is "no answer", never "out of range": a made-up *out of range* would show a mob farther than known.
-- Nothing here answers a distance or a position (RB-02). Allocation-free, except Range.Spells (cold).
local Range = {}
Compat.Range = Range

-- The interaction distances asked (3 the duel, 4 the follow): the others have no known distance (SPEC-11 §2.3).
Range.INTERACT_INDEX = { [3] = true, [4] = true }

local itemCached = {}      -- item id -> true once the client said it has the item's data (kept for the session)
local itemRequested = {}   -- item id -> true once its data were asked for (RB-10: once)

-- A whole positive number that is not secret, as spell and item identifiers are.
local idArg = spellArg

-- Whether item and interaction questions are refused now: true unless the client says, readably, that there is neither
-- a combat lockdown nor a player in combat (RB-05; in doubt they are refused).
function Range.InCombat()
	if lockdown() ~= false then return true end
	local fighting, reason = one("UnitAffectingCombat", "player")
	return reason ~= nil or fighting ~= false
end

-- The positions of group members (M22.4, SPEC-11 §12.3, GD-01; owner's decision of 2026-12-13, SPEC-09 Q134): the only
-- function of the addon that names UnitPosition. It chooses a band, and nothing of a position leaves it: no coordinate
-- and no distance is returned, kept, put on the Bus or written in /atw debug.

-- Only a plain token of a group member: party1-4 or raid1-40. Never an enemy, a target, a nameplate or "player" (the
-- player's own position is read for the comparison only).
local function isMember(unit)
	if IsSecret(unit) or type(unit) ~= "string" then return false end
	return unit:find("^party[1-4]$") ~= nil or unit:find("^raid[1-3]?%d$") ~= nil or unit == "raid40"
end

-- path(unit) -> x, y, mapID, or nil, nil, nil and why; every value is checked for secrecy before anything else (ARC-11).
local function position(path, unit)
	local fn = Resolve(path)
	if type(fn) ~= "function" then return nil, nil, nil, "missing" end
	local ok, x, y, z, map = pcall(fn, unit)
	if not ok then return nil, nil, nil, "error" end
	if IsSecret(x) or IsSecret(y) or IsSecret(z) or IsSecret(map) then return nil, nil, nil, "secret" end
	x, y, map = plainNumber(x), plainNumber(y), plainNumber(map)
	if not (x and y and map) then return nil, nil, nil, "nil" end
	return x, y, map, nil
end

-- The two steps (in yards, ascending) around the squared distance d2: lo the last step under it (0: none), hi the first
-- one at or beyond it (math.huge: none). The distance itself is never returned.
local function between(steps, d2)
	local lo = 0
	for i = 1, #steps do
		local step = steps[i]
		if d2 <= step * step then return lo, step end
		lo = step
	end
	return lo, math.huge
end

-- Range.Member(unit, steps) -> lo, hi, or nil, nil and why: "no-member" (not a group member: nothing is asked),
-- "instance" (in an instance, or the client cannot say: nothing is asked), "missing", "error", "secret", "nil" (no
-- readable position), "elsewhere" (another map than the player's). The flat distance (positionX and positionY, not the
-- height) between the two positions is compared with `steps` and dies here: only the two steps around it come out.
-- Allocation-free.
function Range.Member(unit, steps)
	if not isMember(unit) then return nil, nil, "no-member" end
	local inside = one("IsInInstance")
	if inside ~= false then return nil, nil, "instance" end
	local x, y, map, why = position("UnitPosition", unit)
	if why then return nil, nil, why end
	local px, py, pmap, pwhy = position("UnitPosition", "player")
	if pwhy then return nil, nil, pwhy end
	if map ~= pmap then return nil, nil, "elsewhere" end
	local dx, dy = x - px, y - py
	local d2 = dx * dx + dy * dy
	if d2 ~= d2 then return nil, nil, "nil" end
	return between(steps, d2)
end

-- A range answer of path(a, b): true, false, or nil and why.
local function rangeFlag(path, a, b)
	local value, reason = one(path, a, b)
	if reason then return nil, reason end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value, nil
end

-- Range.Spell(id, unit): whether `unit` is in range of the spell, in combat too ("no-spell", "no-unit", "missing",
-- "error", "secret", "nil"). The same question as the Out of range of M16 (F8).
Range.Spell = Spell.InRange

-- Range.Item(id, unit): whether `unit` is in range of the item, which the character need not have. Besides the reasons
-- above ("no-item" for a bad identifier): "combat" (refused for EVERY unit, group members too, SPEC-09 Q148) and
-- "no-data" (the client does not say it has the item's data: its answer would mean nothing, RB-10).
-- `checked` (here and in Interact) is true only from RangeBands.Band, which in the same call, before its questions, asked
-- Range.InCombat() (false: nothing can change it before the call ends) and found a plain token: a band asks up to eleven
-- of these, and one check for all costs half (M21.4, SPEC-11 §13.3). Anything else, and the check is made here.
function Range.Item(id, unit, checked)
	if not idArg(id) then return nil, "no-item" end
	if checked ~= true and not unitArg(unit) then return nil, "no-unit" end
	if type(Resolve("C_Item.IsItemInRange")) ~= "function" then return nil, "missing" end
	if checked ~= true and Range.InCombat() then return nil, "combat" end
	if not itemCached[id] then
		if one("C_Item.IsItemDataCachedByID", id) ~= true then return nil, "no-data" end
		itemCached[id] = true
	end
	return rangeFlag("C_Item.IsItemInRange", id, unit)
end

-- Range.Interact(unit, index): whether `unit` is within the interaction distance 3 or 4. "combat" as above (the game
-- may answer an addon with its blocked action popup, RB-05), "no-index" for any other distance.
function Range.Interact(unit, index, checked)
	if IsSecret(index) or not Range.INTERACT_INDEX[index] then return nil, "no-index" end
	if checked ~= true and not unitArg(unit) then return nil, "no-unit" end
	if type(Resolve("CheckInteractDistance")) ~= "function" then return nil, "missing" end
	if checked ~= true and Range.InCombat() then return nil, "combat" end
	return rangeFlag("CheckInteractDistance", unit, index)
end

-- Range.UseItem(id): true when the item exists on this client (its data are asked for, once, when the client does not
-- have them yet), false when it does not, nil and why when the client cannot say.
function Range.UseItem(id)
	if not idArg(id) then return nil, "no-item" end
	local exists, reason = rangeFlag("C_Item.DoesItemExistByID", id)
	if exists ~= true then return exists, reason end
	if not itemCached[id] and not itemRequested[id] then
		if one("C_Item.IsItemDataCachedByID", id) == true then
			itemCached[id] = true
		else
			itemRequested[id] = true
			one("C_Item.RequestLoadItemDataByID", id)
		end
	end
	return true, nil
end

-- The player's own spell bank: Enum.SpellBookSpellBank.Player is interface code the dump does not list [probe P19].
local PLAYER_BANK = 0
local MAX_LINES, MAX_SLOTS = 50, 1000   -- no real book is longer: a wrong number never makes a long loop

-- The third answer of C_SpellBook.GetSpellBookItemType (the spell's identifier), nil for a slot that is no spell of the
-- character: the book also lists spells not learned yet and other things. `wanted`: the client's word for a learned
-- spell, where it names one; then only a slot that readably is one counts (SPEC-11 §2.2, M21.2).
local function slotSpell(slotType, slot, wanted)
	local ok, kind, _, id = pcall(slotType, slot, PLAYER_BANK)
	if not ok or not idArg(id) then return nil end
	if wanted ~= nil and (IsSecret(kind) or kind ~= wanted) then return nil end
	return id
end

-- fn(id) under pcall when it answers a readable value, else nil: the functions of a long loop are looked up once.
local function readableOf(fn, id)
	if type(fn) ~= "function" then return nil end
	local ok, value = pcall(fn, id)
	if ok and not IsSecret(value) then return value end
	return nil
end

-- true, false, or nil for an answer that is not a readable boolean.
local function booleanOf(fn, id)
	local value = readableOf(fn, id)
	if type(value) == "boolean" then return value end
	return nil
end

-- Range.Spells(fn): fn(id, harmful, helpful, min, max, known) for every spell of the character's book with a readable
-- range (harmful, helpful: true, false or nil; min, max in yards, max over 0; known: true when the character has
-- learned it, false when the client does not say so). Returns how many, or nil and why.
function Range.Spells(fn)
	local lineInfo, slotType = Resolve("C_SpellBook.GetSpellBookSkillLineInfo"), Resolve("C_SpellBook.GetSpellBookItemType")
	local spellInfo = Resolve("C_Spell.GetSpellInfo")
	local harmful, helpful = Resolve("C_Spell.IsSpellHarmful"), Resolve("C_Spell.IsSpellHelpful")
	if type(lineInfo) ~= "function" or type(slotType) ~= "function" or type(spellInfo) ~= "function" then
		return nil, "missing"
	end
	local lines, reason = whole("C_SpellBook.GetNumSpellBookSkillLines", nil, nil, 0, MAX_LINES, true)
	if reason then return nil, reason end
	-- interface code the dump does not list [probe P19]: without it the game is asked about each spell
	local wanted = Compat.Readable(Resolve("Enum.SpellBookItemType.Spell"))
	local isKnown = Resolve("C_SpellBook.IsSpellKnown")
	local count = 0
	for line = 1, lines do
		local info = readableOf(lineInfo, line)
		local isTable = type(info) == "table"
		local offset = isTable and plainNumber((field(info, "itemIndexOffset")))
		local slots = isTable and plainNumber((field(info, "numSpellBookItems")))
		if offset and slots and slots <= MAX_SLOTS then
			for slot = offset + 1, offset + slots do
				local id = slotSpell(slotType, slot, wanted)
				local spell = id and readableOf(spellInfo, id)
				local max = type(spell) == "table" and plainNumber((field(spell, "maxRange")))
				if max and max > 0 then
					local min = plainNumber((field(spell, "minRange")))
					if min then
						count = count + 1
						fn(id, booleanOf(harmful, id), booleanOf(helpful, id), min, max,
							wanted ~= nil or booleanOf(isKnown, id) == true)
					end
				end
			end
		end
	end
	return count, nil
end

---------------------------------------------------------------------------------------------------------------------
-- The normalized threat read (SPEC-01 §8.3), used from M2. Allocation-free: it fills the caller's record.
---------------------------------------------------------------------------------------------------------------------
local Threat = {}
Compat.Threat = Threat
Threat.MODES = { values = true, state = true, none = true }
-- How many reads ended in each mode and why the values were missing, for /atw debug (numbers only).
Threat.stats = { values = 0, state = 0, none = 0, secret = 0, ["nil"] = 0, error = 0, missing = 0, ["no-unit"] = 0 }

-- Asks a C_Secrets prediction; true only for a readable true. A missing, failing or secret answer is no prediction.
local function predicts(path, unit, mob)
	local fn = Resolve(path)
	if type(fn) ~= "function" then return false end
	local ok, answer = pcall(fn, unit, mob)
	if not ok or IsSecret(answer) then return false end
	return answer == true
end

local function clear(record)
	record.isTanking, record.situation, record.scaledPercent, record.rawPercent, record.rawThreat =
		nil, nil, nil, nil, nil
	record.leadPercent, record.leadSituation, record.leadReason = nil, nil, nil
end

local function finish(record, mode, reason)
	record.reason = reason
	record.source = mode == "none" and "unknown" or "detected"
	local stats = Threat.stats
	stats[mode] = stats[mode] + 1
	if reason then stats[reason] = (stats[reason] or 0) + 1 end
	return mode, record
end

-- The state only (UnitThreatSituation). `reason` says why the values are missing.
local function readState(unit, mob, record, reason)
	local fn = Resolve("UnitThreatSituation")
	if type(fn) ~= "function" then return finish(record, "none", reason or "missing") end
	local ok, status = pcall(fn, unit, mob)
	if not ok then return finish(record, "none", "error") end
	if IsSecret(status) then return finish(record, "none", "secret") end
	if plainNumber(status) == nil then return finish(record, "none", reason or "nil") end
	record.situation = status
	return finish(record, "state", reason)
end

-- Compat.Threat.Read(unit, mob, record) -> mode ("values", "state" or "none"), record. The record (SPEC-02 §1) gets
-- isTanking, situation, scaledPercent, rawPercent, rawThreat (nil when not known), observedAt, source ("detected", or
-- "unknown" with mode none) and reason (nil, "secret", "nil", "error", "missing", "no-unit"):
--   1. ShouldUnitThreatStateBeSecret(unit, mob) true  -> no call, mode none, reason secret;
--   2. ShouldUnitThreatValuesBeSecret(unit, mob) true -> UnitThreatSituation only, mode state, reason secret;
--   3. else UnitDetailedThreatSituation -> mode values; a value that is secret anyway clears the values and the read
--      goes down to the state (reason secret); a missing or failing function too (reason missing or error).
-- The shape of the arguments (token of the mob, as the dump says) and which prediction can be trusted are
-- [probe P2, P3]: they change here only. Without C_Secrets only the checks of the values remain (ARC-11).
function Threat.Read(unit, mob, record)
	clear(record)
	record.observedAt = Compat.Now()
	if IsSecret(unit) or IsSecret(mob) or type(unit) ~= "string" or type(mob) ~= "string" then
		return finish(record, "none", "no-unit")
	end
	if predicts("C_Secrets.ShouldUnitThreatStateBeSecret", unit, mob) then
		return finish(record, "none", "secret")
	end
	if predicts("C_Secrets.ShouldUnitThreatValuesBeSecret", unit, mob) then
		return readState(unit, mob, record, "secret")
	end
	local fn = Resolve("UnitDetailedThreatSituation")
	if type(fn) ~= "function" then return readState(unit, mob, record, "missing") end
	local ok, tanking, status, scaled, raw, threat = pcall(fn, unit, mob)
	if not ok then return readState(unit, mob, record, "error") end
	if IsSecret(tanking) or IsSecret(status) or IsSecret(scaled) or IsSecret(raw) or IsSecret(threat) then
		if not IsSecret(status) and plainNumber(status) then
			record.situation = status
			return finish(record, "state", "secret")
		end
		return readState(unit, mob, record, "secret")
	end
	status = plainNumber(status)
	if status == nil then return finish(record, "none", "nil") end   -- the unit is not on the mob's threat list
	record.situation = status
	if type(tanking) == "boolean" then record.isTanking = tanking end
	record.scaledPercent, record.rawPercent, record.rawThreat = plainNumber(scaled), plainNumber(raw), plainNumber(threat)
	return finish(record, "values", nil)
end

-- One number of a lead function (UnitThreatPercentageOfLead, UnitThreatLeadSituation): the value or nil, and the
-- reason it is missing ("missing", "error", "secret", "nil").
local function leadValue(path, holder, mob)
	local fn = Resolve(path)
	if type(fn) ~= "function" then return nil, "missing" end
	local ok, value = pcall(fn, holder, mob)
	if not ok then return nil, "error" end
	if IsSecret(value) then return nil, "secret" end
	value = plainNumber(value)
	if value == nil then return nil, "nil" end
	return value, nil
end

-- Compat.Threat.ReadLead(holder, mob, record) -> the record, with leadPercent (UnitThreatPercentageOfLead) and
-- leadSituation (UnitThreatLeadSituation) of the unit that holds the mob, nil when unknown, and leadReason (why the
-- percentage, or failing that the situation, is missing). Called once per scan for the holder only (SPEC-03 §1.6,
-- §2.2); the meaning of the percentage is [probe P2]. Allocation-free; a Read of the same record clears these fields.
-- With the values predicted secret the percentage is not asked; with the state predicted secret neither is.
function Threat.ReadLead(holder, mob, record)
	record.leadPercent, record.leadSituation, record.leadReason = nil, nil, nil
	if IsSecret(holder) or IsSecret(mob) or type(holder) ~= "string" or type(mob) ~= "string" then
		record.leadReason = "no-unit"
		return record
	end
	if predicts("C_Secrets.ShouldUnitThreatStateBeSecret", holder, mob) then
		record.leadReason = "secret"
		return record
	end
	local percentReason
	if predicts("C_Secrets.ShouldUnitThreatValuesBeSecret", holder, mob) then
		percentReason = "secret"
	else
		record.leadPercent, percentReason = leadValue("UnitThreatPercentageOfLead", holder, mob)
	end
	local situationReason
	record.leadSituation, situationReason = leadValue("UnitThreatLeadSituation", holder, mob)
	record.leadReason = percentReason or situationReason
	return record
end

-- A record with every field of SPEC-02 §1 (the pool of M2 makes them; tests and the report use this one).
function Threat.NewRecord()
	return { observedAt = 0, source = "unknown", confidence = "unknown" }
end

---------------------------------------------------------------------------------------------------------------------
-- The buttons that target a mob (M21.8, SPEC-11 §10, CK-01 to CK-08): the addon's only protected frames, used by the
-- module's UI/VigilTarget.lua only
---------------------------------------------------------------------------------------------------------------------
-- A click of the player on such a button runs the game's own macro "/targetexact <name>"; the addon targets nobody by
-- itself. By name and not by nameplate token, because the authors of another addon (Reach, MIT, read on 2026-12-13, no code
-- copied) found that Forever ignores a nameplate targeted from an addon [to be tried in game]. With several mobs of one
-- name the game chooses.
--
-- A protected frame may not change in combat, and it makes protected what it is a child of or anchored to: the buttons are
-- children of UIParent and anchored to it alone, never to a frame of the addon (CK-03). In combat the game hides them
-- (VISIBILITY); the addon does nothing: every function below that writes asks for the lockdown first, and under it, or when
-- the client cannot say, answers false, "combat".
local Secure = {}
Compat.Secure = Secure

Secure.TEMPLATE = "SecureActionButtonTemplate"
Secure.VISIBILITY = "[combat] hide; show"
Secure.COMMAND = "/targetexact "
Secure.NAME_BYTES = 200     -- a macro text has a limit of its own, 255 characters: a longer name is refused, never cut

-- What the target command reads as a unit and not as a name, digits and dashes left out ("party1", "boss2", "raid3-target").
local UNIT_WORDS = {}
for word in ("player pet vehicle target focus mouseover cursor none npc questnpc softenemy softfriend softinteract "
	.. "anyenemy anyfriend anyinteract party partypet raid raidpet boss arena arenapet nameplate"):gmatch("%a+") do
	UNIT_WORDS[word] = true
end

local function isUnitWord(name)
	local word = name:lower():gsub("[%d%-]", "")
	while not UNIT_WORDS[word] do
		local shorter = word:match("^(%a+)target$")
		if not shorter then return false end
		word = shorter
	end
	return true
end

-- The macro that targets the mob called `name`, or nil and why: "secret", "nil" (no text), "unsafe" (a name that could end
-- the line, add an option or a condition, or be read as a unit: CK-06). One line, one command, always.
function Secure.TargetMacro(name)
	if IsSecret(name) then return nil, "secret" end
	if plainString(name) == nil then return nil, "nil" end
	if #name > Secure.NAME_BYTES or name:find("[%z\1-\31\127;%[%]|]") or name:find("^%s") or name:find("%s$")
		or isUnitWord(name) then
		return nil, "unsafe"
	end
	return Secure.COMMAND .. name, nil
end

local function secureChange(change, ...)
	if lockdown() ~= false then return false, "combat" end
	if not pcall(change, ...) then return false, "error" end
	return true, nil
end

local function newButton()
	local button = Resolve("CreateFrame")("Button", nil, Compat.UIParent(), Secure.TEMPLATE)
	button:Hide()
	button:RegisterForClicks("LeftButtonUp")
	button:SetAttribute("useOnKeyDown", false)    -- the click does not wait for the player's key setting
	button:SetAttribute("type", "macro")
	button:SetAttribute("macrotext", "")
	return button
end

-- A hidden button with no target, or nil and why: "combat", "missing" (no template, no drivers).
function Secure.TargetButton()
	if lockdown() ~= false then return nil, "combat" end
	if type(Resolve("RegisterStateDriver")) ~= "function" or type(Resolve("UnregisterStateDriver")) ~= "function"
		or type(Resolve("CreateFrame")) ~= "function" then
		return nil, "missing"
	end
	local ok, button = pcall(newButton)
	if not ok or type(button) ~= "table" then return nil, "missing" end
	return button, nil
end

local function writeMacro(button, macro) button:SetAttribute("macrotext", macro) end

-- The mob the button targets, by name; nil for nobody (an empty macro does nothing). A name that is refused (TargetMacro)
-- empties it too and answers false and why.
function Secure.SetTarget(button, name)
	local macro, reason = nil, nil
	if name ~= nil then macro, reason = Secure.TargetMacro(name) end
	local done, why = secureChange(writeMacro, button, macro or "")
	if not done then return false, why end
	return reason == nil, reason
end

local function place(button, left, top, width, height, scale, level)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(level)
	button:SetScale(scale)
	button:SetSize(width, height)
	button:SetPoint("TOPLEFT", Compat.UIParent(), "BOTTOMLEFT", left, top)    -- replaces the one before it
end

-- Its place: the top left corner from the bottom left one of UIParent, in the units of `scale` (CK-03).
function Secure.Place(button, left, top, width, height, scale, level)
	return secureChange(place, button, left, top, width, height, scale, level)
end

-- A shown button is driven by the game, which hides it in combat and shows it after; one that is not wanted loses the
-- driver first, or the game would show it again (CK-04).
local function setShown(button, shown)
	if shown then
		Resolve("RegisterStateDriver")(button, "visibility", Secure.VISIBILITY)
	else
		Resolve("UnregisterStateDriver")(button, "visibility")
		button:Hide()
	end
end
function Secure.Show(button, shown) return secureChange(setShown, button, shown == true) end

ns.CompatParts = nil   -- the last part: nothing but Compat is left on ns
