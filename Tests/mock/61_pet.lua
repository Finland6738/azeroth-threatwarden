-- Mock client, part: the player's pet (M20.2, SPEC-04 §11.1, SPEC-09 Q145). Threatwarden's own.
--
-- Imitates: the unit "pet" (an entity of 50_units.lua that a test summons), GetPetActionInfo(slot) and the events
-- UNIT_PET, UNIT_FLAGS, PET_ATTACK_START that the pet's combat and its summoning fire (the player's own events
-- UNIT_SPELLCAST_SENT, PLAYER_ENTER_COMBAT and START_AUTOREPEAT_SPELL are fired by the tests with Mock.pet.PlayerActs).
-- Dump (../WoW-Addons/docs/api.json, build 70170): GetPetActionInfo is in `globals` WITHOUT a signature, so its results
-- (name, texture, isToken, isActive, ...) and the fixed words of the modes (PET_MODE_AGGRESSIVE, PET_MODE_DEFENSIVE,
-- PET_MODE_PASSIVE, PET_MODE_ASSIST) are an assumption [to be tried in game]; PET_ATTACK_START is in the system PetInfo
-- with no payload, UNIT_PET and UNIT_FLAGS take a unitTarget.
--
-- The pet bar: slots 1-3 are the commands (attack, follow, stay), 8-10 the modes (aggressive, defensive, passive); only
-- the mode set by Mock.pet.SetMode is active. Without a pet the bar answers nothing.
--   Mock.pet.Summon{ key = "wolf", combat = false }   the pet exists (the entity `key`, default "pet"; the token "pet"),
--                                         mode aggressive; fires UNIT_PET
--   Mock.pet.Dismiss()                    the pet is gone; fires UNIT_PET
--   Mock.pet.SetMode("PET_MODE_PASSIVE")  the active mode (nil: none is active)
--   Mock.pet.Answer("mode", how)          "secret" (isActive is secret), "nil" (no result), "error" (the call raises); nil: plain
--   Mock.pet.EnterCombat(), .LeaveCombat()  the pet's combat flag changes and UNIT_FLAGS("pet") fires
--   Mock.pet.Attack()                     PET_ATTACK_START fires (no payload: it does not say who gave the order)
--   Mock.pet.PlayerActs(kind)             "cast" (UNIT_SPELLCAST_SENT), "melee" (PLAYER_ENTER_COMBAT), "auto" (START_AUTOREPEAT_SPELL)
--   Mock.pet.calls                        how many times GetPetActionInfo was called
local Mock = ...
local W = Mock.world

W.pet = W.pet or { mode = "PET_MODE_AGGRESSIVE", answer = nil, calls = 0, exists = false, key = "pet" }
local state = W.pet
local pet = setmetatable({}, {
	__index = function(_, k) return state[k] end,
	__newindex = function(_, k, v) state[k] = v end,
})
Mock.pet = pet

local units = Mock.units

local COMMANDS = { [1] = "PET_ACTION_ATTACK", [2] = "PET_ACTION_FOLLOW", [3] = "PET_ACTION_WAIT" }
local MODES = { [8] = "PET_MODE_AGGRESSIVE", [9] = "PET_MODE_DEFENSIVE", [10] = "PET_MODE_PASSIVE" }

function pet.Summon(def)
	local key = def and def.key or state.key
	state.key = key
	local e = units.Get(key)
	if not e then
		e = units.Add(key, { name = "Pet", class = "WARRIOR", isPlayer = false, playerControlled = true })
	end
	e.dead = false
	e.combat = def and def.combat == true or false
	state.exists = true
	if def and def.mode ~= nil then state.mode = def.mode end
	units.SetToken("pet", key)
	Mock.Fire("UNIT_PET", "player")
	return e
end

function pet.Dismiss()
	state.exists = false
	units.SetToken("pet", nil)
	Mock.Fire("UNIT_PET", "player")
end

function pet.SetMode(word) state.mode = word end

function pet.Answer(question, how)
	if how ~= nil and how ~= "secret" and how ~= "nil" and how ~= "error" then
		error("Mock.pet.Answer: unknown mode " .. tostring(how), 2)
	end
	state.answer = how
end

local function setCombat(on)
	local e = units.Get(state.key)
	if not e or not state.exists then error("Mock.pet: no pet, Summon first", 3) end
	e.combat = on
	Mock.Fire("UNIT_FLAGS", "pet")
end

function pet.EnterCombat() setCombat(true) end
function pet.LeaveCombat() setCombat(false) end
function pet.Attack() Mock.Fire("PET_ATTACK_START") end

function pet.PlayerActs(kind)
	if kind == "cast" then
		Mock.Fire("UNIT_SPELLCAST_SENT", "player", "target", "Cast-0-1", 1234)
	elseif kind == "melee" then
		Mock.Fire("PLAYER_ENTER_COMBAT")
	elseif kind == "auto" then
		Mock.Fire("START_AUTOREPEAT_SPELL")
	else
		error("Mock.pet.PlayerActs: unknown kind " .. tostring(kind), 2)
	end
end

-- name, texture, isToken, isActive, autoCastAllowed, autoCastEnabled
function GetPetActionInfo(slot)
	state.calls = state.calls + 1
	if type(slot) ~= "number" then error("Usage: GetPetActionInfo(index)", 2) end
	if not state.exists then return nil end
	if state.answer == "error" then error("GetPetActionInfo: the mock client fails", 2) end
	if state.answer == "nil" then return nil end
	local name = MODES[slot] or COMMANDS[slot]
	if not name then return nil end
	local active = MODES[slot] ~= nil and MODES[slot] == state.mode
	if state.answer == "secret" and MODES[slot] then active = Mock.Secret("boolean") end
	return name, 132160, true, active, false, false
end
