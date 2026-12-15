-- Clutter: the rules of zero-clutter, which parts of the compact view are shown, out or waiting, and why (SPEC-03 §7,
-- SPEC-02 §3.13, ADR 0003, SPEC-09 Q43). Lua 5.1, no frames, no game event. Threatwarden's own.
--
-- Five parts of the compact Monitor view (SPEC-03 §7.3-§7.4), each "shown", "hidden" (out, back with the `eye` button)
-- or "waiting" (the Coach strip without its room until it has something to say), with the code of the reason:
--   tabs, listhead, footer   "minimal"   the minimal combat view (`view.minimal`): in combat or during a demo, on the
--                                        Monitor tab; the footer stays during a demo (*DEMO*) and comes back while it
--                                        warns (the view calls Clutter.Return("footer", "warning"))
--   focus (the pull bar and  "solo"      not in a group (the pet does not count)
--   the Dungeon Focus list)  "reach"     the reach of the mob tracker is `target` or `none` (SPEC-07 §1.4)
--                            "raid-role" a healer or a damage dealer in a raid (the role read, never guessed); back for a
--                                        danger to the player: another mob in DANGER `aggro` held by the player, or
--                                        the player's own state on another mob in DANGER (SPEC-07 §1.8)
--   strip (the Coach strip)  "quiet"     not in a group: no room until the first message of the fight (the view calls
--                                        Clutter.Return("strip", "message") before it draws one)
-- With `view.focus` or `view.strip` on `always` that part follows no rule; with `view.minimal` off the first three are
-- always shown. During a demo only the minimal view applies (the invented pull must be seen). A part exists only where
-- its view wants it (the pull bar with `multitarget` and `mobs.enabled`, the strip as SPEC-04 §3.1 says): the view
-- draws what exists and asks here only whether it may take its room. Nothing reliable is ever a part (ZC-01): the state
-- badge, UNKNOWN with its reason, the own row and every alert stay where they are.
--
-- ZC-04: in combat a part may only come back, never go. What is out is decided at COMBAT_STARTED (and, out of combat,
-- whenever a rule or a setting changes); during the fight a part comes back for a click (Clutter.Reveal, every part
-- until the end of the fight), a group joined, a danger, a message, a warning, or a setting or role that lifts its
-- rule (cause "rule"), and stays until COMBAT_ENDED. What would take it away (a group left, a role changed, a smaller
-- reach, a setting) waits for the next fight. The reach is the one known at COMBAT_STARTED (the last fight's when the
-- tracker has not read one yet) and is not followed during the fight. The minimal view follows the tab: back on the
-- Monitor tab during a fight it applies again (SPEC-03 §7.3).
--
-- ZC-03: the rules read detected data only: combat (COMBAT_STARTED, COMBAT_ENDED), the group (Compat.Group.InGroup,
-- Compat.Group.InRaid at GROUP_CHANGED and COMBAT_STARTED), the role assigned to the player (PROFILE_ROLE_READ of
-- Data/Profiles.lua; Compat.Unit.Role("player") at COMBAT_STARTED while no such event has arrived), the reach
-- (MobTracker.Reach) and the demo. With NONE or a role that cannot be read every rule of the role gives "shown".
-- ZC-09: no work per frame or tick; in combat MOBS_UPDATED is looked at only while the pull bar is out for
-- "raid-role", and then at most the tracker's list (settings.mobs.max, at most 12).
--
-- Bus: CLUTTER_CHANGED() once after every change of a part's state, or of whether there is something for the `eye`
-- button (a fight or a demo starting or ending with the same parts out). Listens to CONFIG_CHANGED, COMBAT_STARTED,
-- COMBAT_ENDED, GROUP_CHANGED, ENTERING_WORLD, PROFILE_CHANGED, PROFILE_ROLE_READ, MOBS_UPDATED, DEMO_CHANGED and
-- TAB_CHANGED, registered at PLAYER_LOGIN and only while the `zeroclutter` switch is on (ZC-07): off, nothing is
-- registered and every part is "shown". Nothing is saved: the group, the role, the reach, the revealed flag and the
-- returns live for the session (SPEC-02 §3.13). No name or GUID anywhere.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Clutter = {}
ns.Clutter, ns.modules.Clutter = Clutter, Clutter

local Compat, Config = ns.Compat, ns.Config
local type, ipairs, pairs, tostring, next = type, ipairs, pairs, tostring, next

Clutter.PARTS = { "tabs", "listhead", "footer", "focus", "strip" }
Clutter.MINIMAL_PARTS = { tabs = true, listhead = true, footer = true }
Clutter.REASONS = { "minimal", "solo", "reach", "raid-role", "quiet" }
Clutter.CAUSES = { "click", "group", "danger", "message", "warning", "rule" }
local IS_PART, IS_CAUSE = {}, {}
for _, part in ipairs(Clutter.PARTS) do IS_PART[part] = true end
for _, cause in ipairs(Clutter.CAUSES) do IS_CAUSE[cause] = true end
-- The reaches that leave the pull bar nothing to say (SPEC-03 §7.4, rule 2), and the roles of the raid rule (rule 3).
Clutter.SHORT_REACH = { target = true, none = true }
Clutter.RAID_ROLES = { HEALER = true, DAMAGER = true }

local VIEW, MONITOR = "account.settings.view.", "account.settings.monitor."

Clutter.enabled = false          -- the switch was on at login: Bus listeners registered
Clutter.inCombat = false
Clutter.revealed = false         -- the `eye` button (or /atw view): every part shown until the end of the fight
Clutter.group = "solo"           -- "solo", "party" or "raid", read at the events above
Clutter.role, Clutter.roleReason = nil, "unread"   -- the last role read and why it is missing
Clutter.heard = false            -- a PROFILE_ROLE_READ has arrived since the addon was loaded
Clutter.tab = nil                -- the window's tab (TAB_CHANGED), nil until one arrives: then char.ui.lastTab
Clutter.counts = { click = 0, group = 0, danger = 0, message = 0, warning = 0, rule = 0,
	opened = 0, closed = 0, changes = 0, scans = 0 }   -- since the addon was loaded

local out = {}            -- part -> reason: the parts out now (nil: shown)
local offered = false     -- something was out in a fight or a demo: the `eye` button had something to bring back
local returned = {}       -- part -> cause: came back in this fight (or since the last rule decision)
local fight = {}          -- what COMBAT_STARTED decided: fight.focus, fight.strip (reasons), fight.minimal, fight.reach
local function switchOn() return ns.Features ~= nil and ns.Features.On("zeroclutter") end
local function inDemo() return ns.Demo ~= nil and ns.Demo.IsActive ~= nil and ns.Demo.IsActive() == true end
local function get(path) return Config:Get(path) end

local function emit(event, ...)
	if ns.Bus then ns.Bus.Emit(event, ...) end
end

function Clutter.Enabled() return Clutter.enabled end

---------------------------------------------------------------------------------------------------------------------
-- The inputs
---------------------------------------------------------------------------------------------------------------------
local function readGroup()
	if Compat.Group.InRaid() then Clutter.group = "raid"
	elseif Compat.Group.InGroup() then Clutter.group = "party"
	else Clutter.group = "solo" end
end

local function setRole(role, reason)
	if role ~= nil then reason = nil elseif reason == nil then reason = "nil" end
	Clutter.role, Clutter.roleReason = role, reason
end

local function readRole()
	setRole(Compat.Unit.Role("player"))
end

-- The tracker's reach now: "unknown" when the pull bar cannot exist. The demo's invented tracker is never asked.
local function liveReach()
	local Mobs = ns.MobTracker
	if inDemo() or not Mobs or type(Mobs.Reach) ~= "function" then return "unknown", nil end
	local reach, reason = Mobs.Reach()
	if reach == "unknown" and Mobs.lastReach then return Mobs.lastReach, Mobs.lastReasonReach end
	return reach or "unknown", reason
end

-- The reach the rules use: frozen at COMBAT_STARTED during a fight (ZC-04), live out of combat.
function Clutter.Reach()
	if Clutter.inCombat and fight.reach then return fight.reach, fight.reachReason end
	return liveReach()
end

-- The pull bar exists only with the `multitarget` switch and `mobs.enabled` (SPEC-07 §2.3).
local function focusExists()
	return ns.Features ~= nil and ns.Features.On("multitarget") and get("account.settings.mobs.enabled") ~= false
end

Clutter.FocusExists = focusExists

-- The minimal view is on while the setting is and the player has the Monitor window on (the Features page: *minimal* needs
-- *monitor*, M23.4, SPEC-03 §8.5): off, no part is taken out for it. Without that page the window always counts.
local function minimalWanted()
	if get(VIEW .. "minimal") ~= true then return false end
	local FT = ns.FeatureToggles
	return FT == nil or not FT.Active() or FT.Wanted("monitor")
end

local function onMonitor()
	local tab = Clutter.tab
	if tab == nil then tab = ns.Config and ns.Config:LastTab() or "monitor" end
	return tab == "monitor"
end

---------------------------------------------------------------------------------------------------------------------
-- The rules (SPEC-03 §7.3-§7.4)
---------------------------------------------------------------------------------------------------------------------
-- Whether one reason holds with the inputs of now (the reach: the one of the fight, Clutter.Reach).
local HOLDS = {
	solo = function() return Clutter.group == "solo" end,
	reach = function() return Clutter.SHORT_REACH[(Clutter.Reach())] == true end,
	["raid-role"] = function() return Clutter.group == "raid" and Clutter.RAID_ROLES[Clutter.role or ""] == true end,
	quiet = function() return Clutter.group == "solo" end,
}
local FOCUS_REASONS = { "solo", "reach", "raid-role" }   -- in the order of SPEC-03 §7.4

-- The reason the pull bar is out by the rules of `auto`, or nil. `smart`: as if the setting were `auto` (Explain).
local function focusRule(smart)
	if not smart and get(VIEW .. "focus") ~= "auto" then return nil end
	if not focusExists() then return nil end
	for _, reason in ipairs(FOCUS_REASONS) do if HOLDS[reason]() then return reason end end
	return nil
end

-- The reason the Coach strip has no room by the rules of `auto`, or nil.
local function stripRule(smart)
	if not smart and get(VIEW .. "strip") ~= "auto" then return nil end
	if HOLDS.quiet() then return "quiet" end
	return nil
end

-- In combat (ZC-04): a part stays out only for the reason COMBAT_STARTED gave it, while that reason still holds and
-- the setting is still `auto`; any other change can only bring it back.
local function keeps(part, reason)
	if not reason or get(VIEW .. part) ~= "auto" then return nil end
	if part == "focus" and not focusExists() then return nil end
	if HOLDS[reason]() then return reason end
	return nil
end

-- True while the minimal combat view applies (SPEC-03 §7.3): in combat or during a demo, on the Monitor tab, with
-- `view.minimal` on (in combat: on at COMBAT_STARTED and still on), and not revealed.
function Clutter.Minimal()
	if not Clutter.enabled or Clutter.revealed then return false end
	local demo = inDemo()
	if not (Clutter.inCombat or demo) or not onMonitor() then return false end
	local on = minimalWanted()
	if Clutter.inCombat then on = on and fight.minimal == true end
	return on
end

-- The new state of every part into `nextOut`.
local function decide(nextOut)
	for k in pairs(nextOut) do nextOut[k] = nil end
	if not Clutter.enabled then return end
	local demo = inDemo()
	if Clutter.Minimal() then
		for part in pairs(Clutter.MINIMAL_PARTS) do
			if not returned[part] and not (part == "footer" and demo) then nextOut[part] = "minimal" end
		end
	end
	if demo or Clutter.revealed then return end   -- the demo shows its invented pull whole
	local focus, strip
	if Clutter.inCombat then
		focus, strip = keeps("focus", fight.focus), keeps("strip", fight.strip)
	else
		focus, strip = focusRule(false), stripRule(false)
	end
	if focus and not returned.focus then nextOut.focus = focus end
	if strip and not returned.strip then nextOut.strip = strip end
end

local nextOut = {}
-- Decides again and emits CLUTTER_CHANGED when a part changed. In combat the pull bar or the strip that its rule no
-- longer keeps out has come back for `cause` ("rule" when none is given) and stays until COMBAT_ENDED (ZC-04); the
-- parts of the minimal view follow the minimal view itself (the tab, a demo, Clutter.Minimal).
local function refresh(cause)
	decide(nextOut)
	local changed = false
	for _, part in ipairs(Clutter.PARTS) do
		if out[part] ~= nextOut[part] then
			changed = true
			if Clutter.inCombat and out[part] and not nextOut[part] and not Clutter.MINIMAL_PARTS[part]
				and not returned[part] and not Clutter.revealed then
				cause = cause or "rule"
				returned[part] = cause
				Clutter.counts[cause] = Clutter.counts[cause] + 1
			end
			out[part] = nextOut[part]
		end
	end
	local offer = (Clutter.inCombat or inDemo()) and next(out) ~= nil or false
	if offer ~= offered then offered, changed = offer, true end
	if changed then
		Clutter.counts.changes = Clutter.counts.changes + 1
		emit("CLUTTER_CHANGED")
	end
	return changed
end

local function clearFight()
	for k in pairs(returned) do returned[k] = nil end
	Clutter.revealed = false
end

---------------------------------------------------------------------------------------------------------------------
-- What the views ask
---------------------------------------------------------------------------------------------------------------------
-- The state of `part`: "shown", "hidden" or "waiting", and the code of the reason (nil when shown). Off: "shown".
function Clutter.State(part)
	local reason = Clutter.enabled and out[part] or nil
	if reason == nil then return "shown", nil end
	if reason == "quiet" then return "waiting", reason end
	return "hidden", reason
end

function Clutter.Shown(part) return Clutter.State(part) == "shown" end

-- The parts out for the `eye` button, in combat or during a demo only (SPEC-03 §7.5): an array of
-- { part, state, reason, role, roleReason, reach, reachReason }, the view writes the words. Empty when nothing is out.
local hidden = {}
function Clutter.Hidden()
	for i = #hidden, 1, -1 do hidden[i] = nil end
	if not Clutter.enabled or not (Clutter.inCombat or inDemo()) then return hidden end
	for _, part in ipairs(Clutter.PARTS) do
		local state, reason = Clutter.State(part)
		if state ~= "shown" then
			local line = { part = part, state = state, reason = reason }
			if reason == "raid-role" then line.role, line.roleReason = Clutter.role, Clutter.roleReason end
			if reason == "reach" then line.reach, line.reachReason = Clutter.Reach() end
			hidden[#hidden + 1] = line
		end
	end
	return hidden
end

function Clutter.AnyHidden() return #Clutter.Hidden() > 0 end

-- The `eye` button and /atw view: every part shown until the end of the fight (or of the demo). Nothing is saved.
-- Returns true, or false when nothing is out (or the switch is off).
function Clutter.Reveal()
	if not Clutter.AnyHidden() then return false end
	Clutter.revealed = true
	Clutter.counts.click = Clutter.counts.click + 1
	refresh(nil)
	return true
end

-- A part that a view brings back: ("footer", "warning") when the footer's text turns to `warn`, ("strip", "message")
-- before the first alert or tip of the fight is drawn; the cause is one of Clutter.CAUSES. It stays until COMBAT_ENDED
-- (or the next COMBAT_STARTED, or the end of the demo). Returns true when the part was out and is shown now.
function Clutter.Return(part, cause)
	if not Clutter.enabled or not IS_PART[part] or not IS_CAUSE[cause] then return false end
	if out[part] == nil then return false end
	returned[part] = cause
	Clutter.counts[cause] = Clutter.counts[cause] + 1
	refresh(nil)
	return true
end

-- What the *Smart* rules do in the group and with the role of now (the *Smart, now:* line of the Combat view card,
-- UI/Settings.lua): { group, role, roleReason, reach, reachReason, focus = reason or nil, strip = reason or nil }.
-- Off: nil.
function Clutter.Explain()
	if not Clutter.enabled then return nil end
	local reach, reachReason = liveReach()
	local focus = nil
	if focusExists() then
		if Clutter.group == "solo" then focus = "solo"
		elseif Clutter.SHORT_REACH[reach] then focus = "reach"
		elseif Clutter.group == "raid" and Clutter.RAID_ROLES[Clutter.role or ""] then focus = "raid-role" end
	end
	return { group = Clutter.group, role = Clutter.role, roleReason = Clutter.roleReason, reach = reach,
		reachReason = reachReason, focus = focus, strip = stripRule(true) }
end

-- UI/Window.lua (M9.3) counts the openings and closings of the *In combat only* rule here, for /atw debug.
function Clutter.NoteWindow(kind)
	if kind == "opened" or kind == "closed" then Clutter.counts[kind] = Clutter.counts[kind] + 1 end
end

---------------------------------------------------------------------------------------------------------------------
-- The danger to the player (SPEC-03 §7.4, rule 3; ZC-09)
---------------------------------------------------------------------------------------------------------------------
local function dangerToPlayer()
	local Mobs = ns.MobTracker
	if not Mobs or type(Mobs.List) ~= "function" then return false end
	Clutter.counts.scans = Clutter.counts.scans + 1
	local list, n = Mobs.List()
	local monitored = Mobs.monitored
	for i = 1, n or 0 do
		local e = list[i]
		if e and e ~= monitored then
			if e.selfState == "DANGER" then return true end
			local holder = e.holder
			if e.state == "DANGER" and e.reason == "aggro" and type(holder) == "table" and holder.unitToken == "player" then
				return true
			end
		end
	end
	return false
end

---------------------------------------------------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------------------------------------------------
local function onCombatStarted()
	Clutter.inCombat = true
	clearFight()
	readGroup()
	if not Clutter.heard then readRole() end
	-- the decision of this fight (ZC-04): the rules with the inputs of now, the reach the last one known
	fight.reach, fight.reachReason = liveReach()
	fight.minimal = minimalWanted()
	fight.focus, fight.strip = nil, nil
	if not inDemo() then fight.focus, fight.strip = focusRule(false), stripRule(false) end
	refresh(nil)
end

local function onCombatEnded()
	Clutter.inCombat = false
	clearFight()
	fight.focus, fight.strip, fight.minimal, fight.reach, fight.reachReason = nil, nil, nil, nil, nil
	refresh(nil)
end

local function onMobsUpdated()
	if not Clutter.inCombat then
		if not inDemo() then refresh(nil) end   -- the reach of the fight just ended; the demo's steps are not looked at
		return
	end
	-- ZC-09: only while the pull bar is out and may come back for a danger
	if out.focus ~= "raid-role" or returned.focus then return end
	if dangerToPlayer() then Clutter.Return("focus", "danger") end
end

local handlers = {
	CONFIG_CHANGED = function(path)
		if type(path) ~= "string" then return end
		if path:sub(1, #VIEW) == VIEW or path == "account.settings.mobs.enabled" or path == "char.ui.lastTab"
			or path == "account.settings.features.monitor" then
			-- the minimal view turned off during a fight stays off until the next one (ZC-04)
			if Clutter.inCombat and not minimalWanted() then fight.minimal = false end
			refresh("rule")
		end
	end,
	COMBAT_STARTED = onCombatStarted,
	COMBAT_ENDED = onCombatEnded,
	GROUP_CHANGED = function()
		readGroup()
		refresh("group")
	end,
	ENTERING_WORLD = function()
		readGroup()
		refresh("group")
	end,
	PROFILE_CHANGED = function() refresh("rule") end,
	PROFILE_ROLE_READ = function(role, reason)
		Clutter.heard = true
		setRole(role, reason)
		refresh("rule")
	end,
	MOBS_UPDATED = onMobsUpdated,
	DEMO_CHANGED = function()
		clearFight()
		refresh(nil)
	end,
	TAB_CHANGED = function(tabId)
		Clutter.tab = tabId
		refresh(nil)
	end,
}
Clutter.EVENTS = {}
for event in pairs(handlers) do Clutter.EVENTS[#Clutter.EVENTS + 1] = event end
table.sort(Clutter.EVENTS)

-- PLAYER_LOGIN (Core/Init.lua). Nothing with the switch off (ZC-07).
function Clutter.Enable()
	if Clutter.enabled or not switchOn() or not ns.Bus then return false end
	Clutter.enabled = true
	for _, event in ipairs(Clutter.EVENTS) do ns.Bus.On(event, handlers[event]) end
	readGroup()
	local Profiles = ns.Profiles
	if Profiles and Profiles.Enabled and Profiles.Enabled() and Profiles.reason ~= "unread" then
		Clutter.heard = true
		setRole(Profiles.role, Profiles.reason)
	end
	if ns.addon and ns.addon.inCombat then onCombatStarted() else refresh(nil) end
	if ns.addon and ns.addon.AddDebugSection then ns.addon:AddDebugSection("Clutter", Clutter.DebugLines) end
	return true
end
if ns.OnEnable then ns.OnEnable(Clutter.Enable) end

---------------------------------------------------------------------------------------------------------------------
-- /atw debug, section *Clutter* (SPEC-03 §7.7; English, fixed words; never a name or a GUID)
---------------------------------------------------------------------------------------------------------------------
local function onOff(v) return v and "on" or "off" end

function Clutter.DebugLines()
	local c = Clutter.counts
	local reach, reachReason = Clutter.Reach()
	local parts = {}
	for _, part in ipairs(Clutter.PARTS) do
		local state, reason = Clutter.State(part)
		parts[#parts + 1] = part .. " " .. state .. (reason and (" (" .. reason .. ")") or "")
			.. (returned[part] and (" back: " .. returned[part]) or "")
	end
	return {
		"switch: " .. onOff(switchOn()),
		("settings: show %s, hideDelay %s s, minimal %s, focus %s, strip %s"):format(tostring(get(MONITOR .. "show")),
			tostring(get(MONITOR .. "hideDelay")), onOff(get(VIEW .. "minimal") == true), tostring(get(VIEW .. "focus")),
			tostring(get(VIEW .. "strip"))),
		("in combat: %s, demo: %s, tab: %s, group: %s"):format(Clutter.inCombat and "yes" or "no",
			inDemo() and "yes" or "no", onMonitor() and "monitor" or "other", Clutter.group),
		("role read: %s%s, reach: %s%s"):format(tostring(Clutter.role or "none"),
			Clutter.roleReason and (" (" .. tostring(Clutter.roleReason) .. ")") or "", tostring(reach),
			reachReason and (" (" .. tostring(reachReason) .. ")") or ""),
		"parts: " .. table.concat(parts, ", "),
		("revealed: %s, minimal view: %s"):format(Clutter.revealed and "yes" or "no", Clutter.Minimal() and "yes" or "no"),
		("returns: click %d, group %d, danger %d, message %d, warning %d, rule %d"):format(c.click, c.group, c.danger,
			c.message, c.warning, c.rule),
		("window by the rule: opened %d, closed %d; changes %d, danger scans %d"):format(c.opened, c.closed,
			c.changes, c.scans),
	}
end

if ns.addon then ns.addon.Clutter = Clutter end
