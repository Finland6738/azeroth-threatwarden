-- Compat, the nameplates: the frame lookup, hiding the game's frame, the hand-overs of secret values to our widgets
-- (SPEC-10, ADR 0023, 0024). A part of Core/Compat.lua (ADR 0045).
local _, ns = ...
local Compat, P = ns.Compat, ns.CompatParts

local type, pcall, select, pairs = type, pcall, select, pairs
local Resolve, IsSecret, plainString, plainNumber, unitArg, one, withSurname, method =
	P.Resolve, P.IsSecret, P.plainString, P.plainNumber, P.unitArg, P.one, P.withSurname, P.method

---------------------------------------------------------------------------------------------------------------------
-- The nameplates (M14.3, SPEC-10 §3, §5.1, §9, §12; ADR 0023, 0024): the frame lookup, the addons that stop the plates
-- and the hand-overs of secret values to the plates' own widgets.
---------------------------------------------------------------------------------------------------------------------
-- The game's nameplate frames are only looked up here: C_NamePlate.GetNamePlateForUnit(unit, false) (never the forbidden
-- ones), their IsForbidden() and the `UnitFrame` field read with rawget. No field of theirs is written and no other
-- method is called, but SetAlpha and the guard's two hooks on the unit frame (M14.4, §5, below). No CVar is ever
-- written (NP-02). Whether the lookup finds every enemy plate is [probe P14].
local Plates = {}
Compat.Plates = Plates

-- The nameplate addons that stop Threatwarden's plates (§9, SPEC-09 Q69): one place.
Plates.OTHERS = { "Plater", "TidyPlates_ThreatPlates", "TidyPlates", "Kui_Nameplates", "NeatPlates", "ElvUI" }

-- The folder name of the first addon of Plates.OTHERS the client has loaded (or is loading), nil when none (or when the
-- client cannot say: the second value is then "missing"). The name of an addon is not personal data.
function Plates.OthersLoaded()
	local fn = Resolve("C_AddOns.IsAddOnLoaded")
	if type(fn) ~= "function" then return nil, "missing" end
	local others = Plates.OTHERS
	for i = 1, #others do
		local ok, loadedOrLoading, loaded = pcall(fn, others[i])
		if ok and not IsSecret(loadedOrLoading) and not IsSecret(loaded)
			and (loadedOrLoading == true or loaded == true) then
			return others[i], nil
		end
	end
	return nil, nil
end

-- frame:IsForbidden() through a guarded lookup: true, false, or nil when the frame cannot say.
local function forbidden(frame)
	local fn = method(frame, "IsForbidden")
	if not fn then return nil end
	local ok, answer = pcall(fn, frame)
	if not ok or IsSecret(answer) or type(answer) ~= "boolean" then return nil end
	return answer
end

-- Plates.FrameFor(unit) -> the game's nameplate frame of `unit` (the base frame, NamePlateFrame), or nil and why:
-- "no-unit", "missing", "error", "secret", "no-frame" (no plate, or a forbidden one: includeForbidden is false),
-- "forbidden" (the frame says it is). Allocation-free; the frame is never written to.
function Plates.FrameFor(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local fn = Resolve("C_NamePlate.GetNamePlateForUnit")
	if type(fn) ~= "function" then return nil, "missing" end
	local ok, frame = pcall(fn, unit, false)
	if not ok then return nil, "error" end
	if IsSecret(frame) then return nil, "secret" end
	if type(frame) ~= "table" then return nil, "no-frame" end
	local isForbidden = forbidden(frame)
	if isForbidden == nil then return nil, "error" end
	if isForbidden then return nil, "forbidden" end
	return frame, nil
end

-- The nameplate frame of the player's target (SPEC-10 §2.2 *Target*): compared by the plates with their own frames,
-- never with UnitIsUnit. nil and why as FrameFor.
function Plates.TargetFrame() return Plates.FrameFor("target") end

-- Whether the plate of `unit` is behind the player's camera (SPEC-11 §11, M22.3): true or false, or nil and why
-- ("no-unit", "missing", "error", "secret", "nil"). Only for Data/Direction.lua; nothing is measured and no position is
-- asked (SPEC-11 DR-01). Allocation-free: up to a dozen of these a step.
function Plates.BehindCamera(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local value, why = one("C_NamePlateManager.IsNamePlateUnitBehindCamera", unit)
	if why then return nil, why end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value, nil
end

-- The game's option for nameplates outside the screen (the note of the *Vigilwarden* card, SPEC-11 §11.1): true or
-- false, or nil and why ("missing", "error", "secret", "nil"). A client without the option answers nil, which is never
-- taken for *off*. Read only; the name is not in the dump [probe P20].
function Plates.Offscreen()
	local value, why = one("GetCVarBool", "nameplateShowOffscreen")
	if why then return nil, why end
	if type(value) ~= "boolean" then return nil, "nil" end
	return value, nil
end

-- The game's unit frame inside a nameplate frame (its `UnitFrame` field, read with rawget), or nil and why: "no-frame"
-- (not there yet: the game's handler has not run), "forbidden", "error". Read only (§5.1).
function Plates.GameUnitFrame(plateFrame)
	if type(plateFrame) ~= "table" or IsSecret(plateFrame) then return nil, "no-frame" end
	local unitFrame = rawget(plateFrame, "UnitFrame")
	if IsSecret(unitFrame) or type(unitFrame) ~= "table" then return nil, "no-frame" end
	local isForbidden = forbidden(unitFrame)
	if isForbidden == nil then return nil, "error" end
	if isForbidden then return nil, "forbidden" end
	return unitFrame, nil
end

-- Whether a nameplate frame of the game may get a child of the addon: true, or nil and why ("no-frame", "forbidden",
-- "error"). Its IsForbidden is the only method called (NAME_PLATE_CREATED hands the frame over, M14.4).
function Plates.Usable(plateFrame)
	if type(plateFrame) ~= "table" or IsSecret(plateFrame) then return nil, "no-frame" end
	local isForbidden = forbidden(plateFrame)
	if isForbidden == nil then return nil, "error" end
	if isForbidden then return nil, "forbidden" end
	return true, nil
end

-- Hiding and giving back the game's unit frame (M14.4, SPEC-10 §5; ADR 0023). The technique (the alpha of the game's
-- `UnitFrame` and a guard hooked on it) is the one ThreatPlates and Plater use on this client, read for their technique
-- only and rewritten here (ADR 0025); where they move the game's frame, Threatwarden does not (SPEC-09 Q68).
--   * the only writes: unitFrame:SetAlpha(0) to hide it, unitFrame:SetAlpha(1) to give it back;
--   * the guard: the first time a unit frame is hidden, hooksecurefunc(unitFrame, "SetAlpha", guard) and
--     unitFrame:HookScript("OnShow", guard), once per frame for good (a hook cannot be removed: given back, the
--     guard finds the frame out of its table and does nothing). While the addon keeps the frame hidden the guard puts
--     the alpha back to 0, with a flag that keeps it out of its own hook, and tells the plates (Plates.onGuard);
--   * never Hide, Show, SetShown, SetParent, ClearAllPoints, SetPoint, a field, a script, an event of the game's frame.
-- Whether the alpha holds, how often the game puts it back and whether it can be set in combat are [probe P14].
Plates.ALPHA_IN_COMBAT = true            -- [probe P14]: SetAlpha on the game's unit frame is allowed in combat
Plates.alphaInCombat = Plates.ALPHA_IN_COMBAT   -- false once a blocked action blames the addon in combat (§5.3)
Plates.onGuard = nil                     -- function(plateFrame, how) of the plates (UI/Plates.lua): "returned", "lost"
Plates.guardStats = { returned = 0, lost = 0, hooked = 0, hookFailed = 0 }

-- plateFrame -> its unit frame while the addon keeps it hidden, false once given back: a key is never set back to nil
-- (Lua 5.1 rehashes a reused table when a key a collection found nil gets a value again, which allocates: SPEC-10 §11)
local hiddenOf = setmetatable({}, { __mode = "kv" })
local plateOfUnitFrame = setmetatable({}, { __mode = "kv" })   -- unit frame -> its plateFrame, from the first hide
local hooked = setmetatable({}, { __mode = "k" })       -- unit frame -> true once the guard's two hooks are on it
local guarding = false                                   -- our own SetAlpha is running: the guard stays out

local function lockedOut()
	return not Plates.alphaInCombat and Compat.InCombatLockdown()
end

local function setAlpha(unitFrame, alpha)
	guarding = true
	local ok = pcall(unitFrame.SetAlpha, unitFrame, alpha)
	guarding = false
	return ok
end

local function tell(plateFrame, how)
	local fn = Plates.onGuard
	if type(fn) == "function" then pcall(fn, plateFrame, how) end
end

-- Hooked on SetAlpha (self, alpha) and on OnShow (self): the game put the frame back on screen.
local function guard(self, alpha)
	if guarding then return end
	local plateFrame = plateOfUnitFrame[self]
	if plateFrame == nil or hiddenOf[plateFrame] ~= self then return end   -- given back: nothing
	if alpha ~= nil and not IsSecret(alpha) and alpha == 0 then return end   -- the game hid it too
	local s = Plates.guardStats
	if lockedOut() or not setAlpha(self, 0) then
		hiddenOf[plateFrame] = false   -- the game's frame is on screen again: the plates give theirs up (NP-13)
		s.lost = s.lost + 1
		tell(plateFrame, "lost")
		return
	end
	s.returned = s.returned + 1
	tell(plateFrame, "returned")
end

local function hook(unitFrame)
	if hooked[unitFrame] then return end
	hooked[unitFrame] = true
	local s = Plates.guardStats
	local hookFn = Resolve("hooksecurefunc")
	local okAlpha = type(hookFn) == "function" and pcall(hookFn, unitFrame, "SetAlpha", guard)
	local okShow = pcall(unitFrame.HookScript, unitFrame, "OnShow", guard)
	if okAlpha and okShow then s.hooked = s.hooked + 1 else s.hookFailed = s.hookFailed + 1 end
end

-- Plates.HideGameFrame(plateFrame) -> true, or false and why: "no-frame" (no unit frame yet: the game's handler has
-- not run), "forbidden", "error", "combat" (the alpha is set out of combat only, §5.3), "blocked" (the client blocked
-- it just now). Allocation-free after the first time a frame is hidden.
function Plates.HideGameFrame(plateFrame)
	local unitFrame, why = Plates.GameUnitFrame(plateFrame)
	if not unitFrame then return false, why end
	if lockedOut() then
		if hiddenOf[plateFrame] == unitFrame then return true, nil end   -- still hidden from before the fight
		return false, "combat"
	end
	hook(unitFrame)
	plateOfUnitFrame[unitFrame] = plateFrame
	hiddenOf[plateFrame] = unitFrame
	local before = Plates.alphaInCombat
	if not setAlpha(unitFrame, 0) then
		hiddenOf[plateFrame] = false
		return false, "error"
	end
	if before and not Plates.alphaInCombat then   -- a blocked action blamed the addon during the call
		hiddenOf[plateFrame] = false
		return false, "blocked"
	end
	return true, nil
end

-- Plates.ShowGameFrame(plateFrame) -> true (given back, or never hidden by the addon: "not-hidden"), or false and why:
-- "combat" (still hidden: the alpha is set out of combat only), "error". Only a frame the addon hid is touched.
function Plates.ShowGameFrame(plateFrame)
	if type(plateFrame) ~= "table" then return true, "not-hidden" end
	local unitFrame = hiddenOf[plateFrame]
	if not unitFrame then return true, "not-hidden" end
	if lockedOut() then return false, "combat" end
	hiddenOf[plateFrame] = false   -- first: the guard leaves it alone from now on
	if not setAlpha(unitFrame, 1) then return false, "error" end
	return true, nil
end

-- Whether the addon keeps the game's unit frame of this plate hidden.
function Plates.IsHidden(plateFrame) return type(plateFrame) == "table" and not not hiddenOf[plateFrame] end

-- Every game frame the addon keeps hidden, given back (PLAYER_LOGOUT, the plates turned off). Returns how many were
-- given back and how many are left (combat, §5.3).
function Plates.ShowAllGameFrames()
	local given, left = 0, 0
	for plateFrame, unitFrame in pairs(hiddenOf) do
		if unitFrame then
			if Plates.ShowGameFrame(plateFrame) then given = given + 1 else left = left + 1 end
		end
	end
	return given, left
end

-- How many game frames the addon keeps hidden now.
function Plates.HiddenCount()
	local n = 0
	for _, unitFrame in pairs(hiddenOf) do if unitFrame then n = n + 1 end end
	return n
end

-- The hand-overs (§3, ADR 0024): each calls the game and gives its answer to a widget of the plates in the same
-- statement; the value is never compared, kept, put on the Bus or returned. The widgets are the plates' own
-- (StatusBar, FontString, Texture). Each returns ok (true when the widget got the game's answer) and how: nil (a
-- readable answer), "secret" (handed unread), "nil" (no answer), "missing", "error", "no-unit", "no-widget", "no-kind".
-- The interpolation of the bars is Enum.StatusBarInterpolation.Immediate, looked up when used [to be tried in game].
local function enumValue(path)
	local value = Resolve(path)
	if IsSecret(value) then return nil end
	return plainNumber(value)
end

local function widget(w) return type(w) == "table" and not IsSecret(w) end

local function handHealth(bar, maxFn, fn, unit, interpolation)
	if interpolation then
		bar:SetMinMaxValues(0, maxFn(unit), interpolation)
		bar:SetValue(fn(unit, false), interpolation)
	else
		bar:SetMinMaxValues(0, maxFn(unit))
		bar:SetValue(fn(unit, false))
	end
end

-- The health bar's interpolation is a constant of the client: looked up until found, then kept (it is asked at every
-- health event, SPEC-10 §11).
local immediate

-- The health bar: UnitHealthMax and UnitHealth (no prediction) straight into SetMinMaxValues and SetValue (§2.2).
function Plates.FillHealth(bar, unit)
	if not widget(bar) then return false, "no-widget" end
	if not unitArg(unit) then return false, "no-unit" end
	local maxFn, fn = Resolve("UnitHealthMax"), Resolve("UnitHealth")
	if type(maxFn) ~= "function" or type(fn) ~= "function" then return false, "missing" end
	if immediate == nil then immediate = enumValue("Enum.StatusBarInterpolation.Immediate") end
	if not pcall(handHealth, bar, maxFn, fn, unit, immediate) then
		return false, "error"
	end
	return true, nil
end

-- Writes one answer into the widget and into each of `copies` (the halo of the plate's text, M14.5): the same
-- statement-level hand-over, nothing kept.
local function setTexts(text, copies, value)
	text:SetText(value)
	if copies then
		for i = 1, #copies do copies[i]:SetText(value) end
	end
end

-- The name: the answer of UnitName into SetText, with the surname of a player (withSurname above), a secret one as it is; `unknown` (the text of PLATE_NAME_UNKNOWN, given by the view)
-- when there is none or the call fails. `copies` (optional, a list of FontStrings) get the same text from the same
-- answer. A readable name is shown, never kept.
function Plates.FillName(text, unit, unknown, copies)
	if not widget(text) then return false, "no-widget" end
	if not unitArg(unit) then return false, "no-unit" end
	local fn = Resolve("UnitName")
	local ok, name, how, second = false, nil, "missing", nil
	if type(fn) == "function" then
		ok, name, second = pcall(fn, unit)
		how = ok and "nil" or "error"
	end
	if ok and IsSecret(name) then
		if pcall(setTexts, text, copies, name) then return true, "secret" end
		return false, "error"
	end
	if ok and plainString(name) then
		if pcall(setTexts, text, copies, withSurname(unit, name, second)) then return true, nil end
		how = "error"
	end
	pcall(setTexts, text, copies, unknown)
	return false, how
end

-- The casts (M14.6): per kind the info and duration functions, where `notInterruptible` is in the info answers and
-- which way the timer runs (Enum.StatusBarTimerDirection, interface code: a cast fills, a channel empties) [game].
local CASTS = {
	cast = { info = "UnitCastingInfo", duration = "UnitCastingDuration", lock = 8, direction = "ElapsedTime" },
	channel = { info = "UnitChannelInfo", duration = "UnitChannelDuration", lock = 7, direction = "RemainingTime" },
}
Plates.CASTS = CASTS

local function handTimer(bar, fn, unit, interpolation, direction)
	bar:SetTimerDuration(fn(unit), interpolation, direction)
end

-- The two directions of the timer, looked up until found, then kept (asked at every cast, SPEC-10 §11).
local directions = {}

-- The cast bar: the duration object of the cast or channel straight into SetTimerDuration; the game animates it (no
-- OnUpdate, NP-15). "missing" also when the client does not name the two enumerations.
function Plates.FillCast(bar, unit, kind)
	local cast = CASTS[kind]
	if not cast then return false, "no-kind" end
	if not widget(bar) then return false, "no-widget" end
	if not unitArg(unit) then return false, "no-unit" end
	local fn = Resolve(cast.duration)
	if immediate == nil then immediate = enumValue("Enum.StatusBarInterpolation.Immediate") end
	local direction = directions[kind]
	if direction == nil then
		direction = enumValue("Enum.StatusBarTimerDirection." .. cast.direction)
		directions[kind] = direction
	end
	if type(fn) ~= "function" or immediate == nil or direction == nil then return false, "missing" end
	if not pcall(handTimer, bar, fn, unit, immediate, direction) then return false, "error" end
	return true, nil
end

-- Hands the spell's name (to the text and its halo copies) and icon over; "nil" when the unit casts nothing. A secret
-- name is a cast whose answers are hidden: handed over all the same.
local function handSpell(text, icon, copies, fn, unit)
	local name, _, textureID = fn(unit)
	if not IsSecret(name) and name == nil then return "nil" end
	setTexts(text, copies, name)
	icon:SetTexture(textureID)
	return nil
end

-- The spell of the cast bar: its name into SetText (and into each of `copies`, the halo, M14.6) and its icon into
-- SetTexture; no spell id is kept or sent (§3). false and "nil" when the unit casts nothing of that kind.
function Plates.FillSpell(text, icon, unit, kind, copies)
	local cast = CASTS[kind]
	if not cast then return false, "no-kind" end
	if not widget(text) or not widget(icon) then return false, "no-widget" end
	if not unitArg(unit) then return false, "no-unit" end
	local fn = Resolve(cast.info)
	if type(fn) ~= "function" then return false, "missing" end
	local ok, how = pcall(handSpell, text, icon, copies, fn, unit)
	if not ok then return false, "error" end
	if how then return false, how end
	return true, nil
end

-- Whether the unit casts something now (M14.6, for a plate that appears during a cast): "cast", "channel", or nil and
-- how ("nil": nothing; "missing", "error", "no-unit"). Only whether the first answer (the spell's name) is there is
-- looked at: a secret name is a cast (never read).
local function casting(fn, unit)
	local name = fn(unit)
	return IsSecret(name) or name ~= nil
end

function Plates.Casting(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local how = "missing"
	for i = 1, 2 do
		local kind = i == 1 and "cast" or "channel"
		local fn = Resolve(CASTS[kind].info)
		if type(fn) == "function" then
			local ok, yes = pcall(casting, fn, unit)
			if ok and yes then return kind, nil end
			if not ok then how = "error" elseif how == "missing" then how = "nil" end
		end
	end
	return nil, how
end

-- Whether the client says the spell casting answers of the unit will be secret (C_Secrets
-- .ShouldUnitSpellCastingBeSecret): true, false, or nil and why. For /atw debug only (SPEC-10 §2.2).
function Plates.CastSecret(unit)
	if not unitArg(unit) then return nil, "no-unit" end
	local value, reason = one("C_Secrets.ShouldUnitSpellCastingBeSecret", unit)
	if reason then return nil, reason end
	return value == true, nil
end

-- The `at`-th answer of fn(unit).
local function answerAt(fn, unit, at) return (select(at, fn(unit))) end

local function paint(texture, colour)
	if type(colour) == "table" then
		pcall(texture.SetVertexColor, texture, colour.r or 1, colour.g or 1, colour.b or 1, colour.a or 1)
	end
end

-- A potentially secret boolean of the unit picks one of two colours of the addon (SPEC-10 §3, SPEC-09 Q70):
-- readable, the addon paints `yes` or `no`; secret, the game does (SetVertexColorFromBoolean); unknown, `no`.
-- Returns the readable flag, or nil and how.
local function chooseColour(fill, flag, how, yes, no)
	if how == "secret" then
		if pcall(fill.SetVertexColorFromBoolean, fill, flag, yes, no) then return nil, "secret" end
		paint(fill, no)
		return nil, "error"
	end
	if how then
		paint(fill, no)
		return nil, how
	end
	paint(fill, flag and yes or no)
	return flag, nil
end

-- One boolean answer of the client kept raw for a hand-over: flag, how (nil readable, "secret", "nil", "error",
-- "missing"). A secret is returned only to the hand-over functions below, never out of this file.
local function rawFlag(fn, unit, at)
	if type(fn) ~= "function" then return nil, "missing" end
	local ok, flag
	if at then ok, flag = pcall(answerAt, fn, unit, at) else ok, flag = pcall(fn, unit) end
	if not ok then return nil, "error" end
	if IsSecret(flag) then return flag, "secret" end
	if type(flag) ~= "boolean" then return nil, "nil" end
	return flag, nil
end

-- The look of a cast by `notInterruptible` of the info answers (M18.9, SPEC-10 §7.1). `look` is the view's own table of
-- four regions: `fill` and `square` take a colour, `lock` and `sign` (the symbol of every other look) their alpha.
--   readable        the addon chooses: `locked` with the lock, or `normal` with the sign;
--   secret          the game chooses with the same flag, never read: SetVertexColorFromBoolean on the two colours,
--                   SetAlphaFromBoolean on the two symbols. All four or none: if one fails, the look is not known;
--   nil or error    `unknown` with the sign: neither the lock nor the look of a cast that can be interrupted.
-- Returns the readable flag, or nil and how. The colours are UI/Theme.lua's ({ r, g, b, a } or colour objects).
local function handLook(look, flag, locked, normal)
	look.fill:SetVertexColorFromBoolean(flag, locked, normal)
	look.square:SetVertexColorFromBoolean(flag, locked, normal)
	look.lock:SetAlphaFromBoolean(flag, 1, 0)
	look.sign:SetAlphaFromBoolean(flag, 0, 1)
end

local function drawLook(look, colour, locked)
	paint(look.fill, colour)
	paint(look.square, colour)
	look.lock:SetAlpha(locked and 1 or 0)
	look.sign:SetAlpha(locked and 0 or 1)
end

function Plates.FillLock(look, unit, kind, locked, normal, unknown)
	local flag, how = nil, "no-unit"
	local cast = CASTS[kind]
	if not cast then how = "no-kind"
	elseif unitArg(unit) then flag, how = rawFlag(Resolve(cast.info), unit, cast.lock) end
	if how == "secret" then
		if pcall(handLook, look, flag, locked, normal) then return nil, "secret" end
		how = "error"
	end
	if how then flag = nil end
	pcall(drawLook, look, how and unknown or flag and locked or normal, flag == true)
	return flag, how
end

-- Shows `region` only while the cast can be interrupted, the game choosing with the secret flag (M18.9: the words of X1
-- above a plate's name). Returns whether the flag was handed over; if not, the region is shown.
function Plates.ShowInterruptible(region, unit, kind)
	local cast = CASTS[kind]
	if cast and unitArg(unit) then
		local flag, how = rawFlag(Resolve(cast.info), unit, cast.lock)
		if how == "secret" and pcall(region.SetAlphaFromBoolean, region, flag, 0, 1) then return true end
	end
	pcall(region.SetAlpha, region, 1)
	return false
end

-- Whether the cast of `kind` going on can be interrupted (M17.3, SPEC-04 TA-05): the only reading of
-- `notInterruptible`, kept nowhere and passed to no one. true for a readable false (it can), false for a readable true
-- (it cannot); otherwise nil and why: "secret", "nil" (no boolean: no cast, or the client gave none), "error",
-- "missing", "no-kind", "no-unit". Never true from an answer that is not readable [probe P16].
function Plates.Interruptible(unit, kind)
	local cast = CASTS[kind]
	if not cast then return nil, "no-kind" end
	if not unitArg(unit) then return nil, "no-unit" end
	local flag, how = rawFlag(Resolve(cast.info), unit, cast.lock)
	if how then return nil, how end
	return flag == false, nil
end

-- The colour of a mob already taken by others (UnitIsTapDenied): readable, `tapped` or `colour` (the reaction's);
-- secret, the game picks one of the two (SetVertexColorFromBoolean); nil or an error, `colour`. Returns the readable
-- flag, or nil and how.
function Plates.FillTapped(fill, unit, tapped, colour)
	if not widget(fill) then return nil, "no-widget" end
	if not unitArg(unit) then return nil, "no-unit" end
	local flag, how = rawFlag(Resolve("UnitIsTapDenied"), unit)
	return chooseColour(fill, flag, how, tapped, colour)
end

-- The raid marker (GetRaidTargetIndex, 1-8 or nil) on `texture`, which holds the game's sheet of 4 x 4 cells: readable,
-- the coordinates of its cell; secret, the index goes unread to SetSpriteSheetCell, which counts the cells the same way
-- and is what the game's own target frame calls (ADR 0024, update of 2026-12-20). Only type() looks at it first, so "no
-- marker" is told apart even where the client hides it. The view shows or hides the texture by the first answer. A
-- texture that got a secret may answer secret coordinates from then on: nobody asks for them. The texture is the
-- view's own, so it is not checked for secrecy (asked for 40 plates at turning on, SPEC-10 §11).
function Plates.FillMarker(texture, unit)
	if type(texture) ~= "table" then return false, "no-widget" end
	if not unitArg(unit) then return false, "no-unit" end
	local fn = Resolve("GetRaidTargetIndex")
	if type(fn) ~= "function" then return false, "missing" end
	local ok, index = pcall(fn, unit)
	if not ok then return false, "error" end
	if type(index) ~= "number" then return false, "nil" end
	if IsSecret(index) then
		if pcall(texture.SetSpriteSheetCell, texture, index, 4, 4) then return true, "secret" end
		return false, "refused"
	end
	if index < 1 or index > 8 or index % 1 ~= 0 then return false, "nil" end
	local left, top = (index - 1) % 4 / 4, index > 4 and 0.25 or 0
	texture:SetTexCoord(left, left + 0.25, top, top + 0.25)
	return true, nil
end

-- For the files of Core/Compat/ that load after this one.
P.answerAt = answerAt
