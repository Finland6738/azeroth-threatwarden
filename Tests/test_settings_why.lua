-- Disabled settings explain why (M20.4, SPEC-11 §3.6, EX-01-EX-06, issue #216): the core registers every control a card
-- can disable and Vigilwarden's UI/SettingsWhy.lua gives the reason. Each control is disabled in each of its ways and its
-- line read; a disabled control that nothing registered or explains fails. Without the module, with a switch or its
-- setting off, no line is added and the tooltips the core already had stay as they were.

local MODULE = "AzerothThreatwarden_Vigilwarden"
local CONTROLS = 101     -- 54, since M23.3 the 39 switches of the Features page and its button, since M23.4b the notice,
                         -- since M23.5 four of the Plateswarden card that draw from the threat on the plates, since M25.6 the switch of the news
                         -- (with the `news` switch on), since `group-distance-place` the *Position* of the group labels

before_boot(function(M) M.before21 = true end)

-- every part with a card of its own on, so that every control exists
local function on(M)
	M.features = { vigilwarden = true, explain = true, plates = true, platethreat = true, callicons = true,
		classadvice = true, tactics = true, cursorthreat = true, alertflash = true, proximity = true, rangebands = true,
		restguard = true, clicktarget = true, direction = true, groupdistance = true, ccannounce = true, poolalert = true,
		featuretoggles = true, news = true }
end

local function ATW() return AzerothThreatwarden end
local function Settings() return ATW().Settings end
local function Config() return ATW().Config end
local function Tooltip() return ATW().Widgets.Tooltip end
local function Why() return Mock.moduleNs[MODULE].why end
local function L(key) return ATW().L[key] end
local function set(path, value) truthy(Config():Set(path, value), path) end

local function open()
	ATW().Window:OpenPage("settings")
	local view = ATW().SettingsWindow.View()
	view:Refresh()
	return view.settings, view
end

-- The Features page too (M23.3): its rows and its button are controls with a reason of their own.
local function openFeatures()
	ATW().Window:OpenPage("features")
	local view = ATW().SettingsWindow.View()
	view:Refresh()
	return view.features, view
end

-- The tooltip the pointer raises on `frame`, or nil.
local function hover(frame)
	Tooltip().Hide()
	Mock.RunScript(frame, "OnEnter")
	local lines = Tooltip().IsShown() and Tooltip().Lines() or nil
	Mock.RunScript(frame, "OnLeave")
	return lines
end

local function entry(id)
	for _, e in ipairs(Settings().controls) do if e.id == id then return e end end
	error("no control " .. id)
end

-- Every frame the pointer can be on for a control: itself, its slider, its segments and its line.
local function frames(e)
	local list = { e.row }
	if e.control.rows then
		for _, b in ipairs(e.control.rows) do
			if b.choice and b.choice.disabled then list[#list + 1] = b end
		end
		return list
	end
	list[#list + 1] = e.control
	list[#list + 1] = e.control.slider
	for _, b in pairs(e.control.buttons or {}) do list[#list + 1] = b end
	return list
end

local function says(ids, key)
	for _, id in ipairs(ids) do
		local e = entry(id)
		truthy(Settings().IsOff(e.control), id .. " is disabled")
		for _, frame in pairs(frames(e)) do
			local lines = hover(frame)
			truthy(lines, id .. ": a line")
			eq(#lines, 2, id .. ": the name and the reason")
			truthy(lines[1] ~= "", id .. ": the name")
			eq(lines[2], L(key), id)
		end
	end
end

-- Every disabled button or slider of the page belongs to a registered control with a reason.
local function nothingLeftOut(view)
	local known = {}
	for _, e in ipairs(Settings().controls) do
		for _, frame in pairs(frames(e)) do known[frame] = e.id end
	end
	local function walk(root)
		local kind = root:GetObjectType()
		if (kind == "Button" or kind == "CheckButton" or kind == "Slider") and root:IsShown() and not root:IsEnabled() then
			truthy(known[root], "a disabled " .. kind .. " that Settings.Disables does not know")
			truthy(Why().Key(known[root]), known[root] .. " has a reason")
		end
		for _, child in ipairs({ root:GetChildren() }) do walk(child) end
	end
	walk(view)
end

local ADVICE_IDS = { "adv_drop", "adv_lower", "adv_taunt", "adv_protect", "tacEnabled" }
local TACTIC_IDS = { "tac_interrupt", "tac_control", "tac_weaken", "tac_strip", "tac_toTank" }
local function join(...)
	local out = {}
	for _, list in ipairs({ ... }) do for _, v in ipairs(list) do out[#out + 1] = v end end
	return out
end

describe("disabled settings explain why (SPEC-11 §3.6)", function()
	before_boot(on)

	it("registers every control of the cards once, each with a reason in the table", function()
		open()
		openFeatures()
		local seen = {}
		for _, e in ipairs(Settings().controls) do
			falsy(seen[e.id], e.id .. " once")
			seen[e.id] = true
			truthy(Why().rules[e.id], e.id .. " has a rule")
		end
		local n = 0
		for id in pairs(Why().rules) do
			truthy(seen[id], id .. " is registered")
			n = n + 1
		end
		eq(n, CONTROLS)
		eq(#Mock.errors, 0)
	end)

	it("says on the Features page the sentence of the row, for every switch that cannot be used", function()
		local f, view = openFeatures()
		set("account.settings.coach.enabled", false)
		set("account.settings.vigil.proximity.enabled", false)
		view:Refresh()
		local n = 0
		for _, row in ipairs(ATW().FeatureToggles.LIST) do
			local e = f.byId[row.id]
			local reason = ATW().FeaturesPage.Reason(row.id)
			if reason then
				n = n + 1
				truthy(Settings().IsOff(e.switch), row.id)
				eq(Why().Key("feat_" .. row.id) ~= nil, true, row.id)
				for _, frame in pairs(frames(entry("feat_" .. row.id))) do
					local lines = hover(frame)
					truthy(lines, row.id .. ": a line")
					eq(lines[2], reason, row.id)
					eq(lines[1], e.line.label:GetText(), row.id)
				end
			else
				falsy(Settings().IsOff(e.switch), row.id)
				for _, frame in pairs(frames(entry("feat_" .. row.id))) do isNil(hover(frame), row.id) end
			end
		end
		truthy(n >= 8, "switches that cannot be used: " .. n)
		nothingLeftOut(view)
	end)

	it("says why in the default settings", function()
		local f, view = open()
		says({ "reload" }, "WHY_OFF_RELOAD")
		says({ "mobWindowAuto" }, "WHY_OFF_MOBWINDOW")
		eq(hover(entry("reload").control)[1], f.reload:GetLabel())
		eq(hover(entry("mobWindowAuto").row)[1], f.mobWindowAuto.label:GetText())
		nothingLeftOut(view)
	end)

	it("says nothing on a control that works", function()
		open()
		set("char.ui.mobs.window", true)
		open()
		for _, id in ipairs({ "mobWindowAuto", "alertsSound", "advEnabled", "deleteAll" }) do
			for _, frame in pairs(frames(entry(id))) do isNil(hover(frame), id) end
		end
	end)

	it("says why a window that stays open has no delay, on its slider and its line", function()
		set("account.settings.monitor.show", "always")
		local _, view = open()
		says({ "hideDelay" }, "WHY_OFF_SHOW_MODE")
		nothingLeftOut(view)
	end)

	it("says why there is no pull bar and no strip, in one line instead of the card's own", function()
		set("account.settings.mobs.enabled", false)
		set("account.settings.coach.enabled", false)
		set("account.settings.alerts.window", false)
		set("account.settings.recording.notice", false)
		local _, view = open()
		says({ "viewFocus" }, "WHY_OFF_FOCUS")
		says({ "viewStrip" }, "WHY_OFF_STRIP")
		nothingLeftOut(view)
	end)

	it("says the alerts and the Coach are off", function()
		set("account.settings.alerts.enabled", false)
		set("account.settings.coach.enabled", false)
		local _, view = open()
		says({ "alertsWindow", "alertsVisual", "alertsSound", "alertsMobs" }, "WHY_OFF_ALERTS")
		says(join({ "platesAdvice", "sigOtherMob", "sigSpread", "sigDrop", "advEnabled" }, ADVICE_IDS, TACTIC_IDS),
			"WHY_OFF_COACH")
		nothingLeftOut(view)
	end)

	it("says the first cause in order: the Coach, then the advice, then the tactics", function()
		set("account.settings.advice.enabled", false)
		set("account.settings.tactics.enabled", false)
		local _, view = open()
		says(join(ADVICE_IDS, TACTIC_IDS), "WHY_OFF_ADVICE")
		nothingLeftOut(view)
		set("account.settings.advice.enabled", true)
		view:Refresh()
		says(TACTIC_IDS, "WHY_OFF_TACTICS")
		set("account.settings.coach.enabled", false)
		view:Refresh()
		says(TACTIC_IDS, "WHY_OFF_COACH")
	end)

	it("says the threat near the cursor is off, on its four sliders, and nothing with it on", function()
		local ids = { "cursorX", "cursorY", "cursorSize", "cursorOpacity" }
		local _, view = open()
		says(ids, "WHY_OFF_CURSOR")
		nothingLeftOut(view)
		set("account.settings.vigil.cursor.enabled", true)
		view:Refresh()
		for _, id in ipairs(ids) do falsy(Settings().IsOff(entry(id).control), id) end
	end)

	it("says why the plate mark is off: the client, Vigilwarden, then its proximity (M21.6)", function()
		local _, view = open()
		says({ "platesVigilMark" }, "WHY_OFF_NEAR_CARD")
		set("account.settings.vigil.proximity.enabled", true)
		view:Refresh()
		falsy(Settings().IsOff(entry("platesVigilMark").control))
		set("account.settings.vigil.enabled", false)
		view:Refresh()
		truthy(Settings().IsOff(entry("platesVigilMark").control))
		eq(Why().Key("platesVigilMark"), "WHY_OFF_VIGIL")
		nothingLeftOut(view)
		set("account.settings.vigil.enabled", true)
		view:Refresh()
		ATW().Compat.capabilities.ranges = { state = "missing" }
		view:Refresh()
		says({ "platesVigilMark" }, "WHY_OFF_CLIENT")
		nothingLeftOut(view)
	end)

	it("says enemy proximity is off on its own controls, and why the client offers no range", function()
		local ids = { "nearSolo", "nearOffset", "nearSound", "nearGhost", "rest", "click" }
		local _, view = open()
		says(ids, "WHY_OFF_PROXIMITY")
		falsy(Settings().IsOff(entry("near").control))
		nothingLeftOut(view)
		set("account.settings.vigil.proximity.enabled", true)
		view:Refresh()
		for _, id in ipairs(ids) do falsy(Settings().IsOff(entry(id).control), id) end
		ATW().Compat.capabilities.ranges = { state = "missing" }
		view:Refresh()
		says({ "near", "nearSolo", "nearOffset", "nearSound", "nearGhost", "rest", "restInns", "click" }, "WHY_OFF_CLIENT")
		nothingLeftOut(view)
	end)

	it("says why the hint behind the camera and its height are off (M22.3)", function()
		local _, view = open()
		says({ "direction", "directionY" }, "WHY_OFF_PROXIMITY")
		set("account.settings.vigil.proximity.enabled", true)
		view:Refresh()
		falsy(Settings().IsOff(entry("direction").control))
		says({ "directionY" }, "WHY_OFF_DIRECTION")
		set("account.settings.vigil.direction.enabled", true)
		view:Refresh()
		falsy(Settings().IsOff(entry("directionY").control))
		nothingLeftOut(view)
		ATW().Compat.api["plates.BehindCamera"] = { state = "missing" }
		view:Refresh()
		says({ "direction" }, "WHY_OFF_CLIENT")
		nothingLeftOut(view)
	end)

	it("says why the group distance and its choice for a damage dealer are off (M22.4)", function()
		local _, view = open()
		falsy(Settings().IsOff(entry("group").control))
		says({ "groupDps", "groupPlace" }, "WHY_OFF_GROUP")
		set("account.settings.vigil.group.enabled", true)
		view:Refresh()
		falsy(Settings().IsOff(entry("groupDps").control))
		falsy(Settings().IsOff(entry("groupPlace").control))
		nothingLeftOut(view)
		ATW().Compat.capabilities.ranges = { state = "missing" }
		view:Refresh()
		says({ "group", "groupDps", "groupPlace" }, "WHY_OFF_CLIENT")
		nothingLeftOut(view)
	end)

	it("says why the inns choice of the rest guard is off: the proximity, then the guard (M21.7)", function()
		local _, view = open()
		says({ "restInns" }, "WHY_OFF_PROXIMITY")
		set("account.settings.vigil.proximity.enabled", true)
		view:Refresh()
		falsy(Settings().IsOff(entry("restInns").control))
		set("account.settings.vigil.rest.enabled", false)
		view:Refresh()
		says({ "restInns" }, "WHY_OFF_REST")
		falsy(Settings().IsOff(entry("rest").control))
		nothingLeftOut(view)
	end)

	it("says why the announcement's channel and switch are off: the client, then the switch (M24.4)", function()
		local f, view = open()
		says({ "announceChannel" }, "WHY_OFF_ANNOUNCE")
		falsy(Settings().IsOff(entry("announceEnabled").control))
		set("account.settings.announce.enabled", true)
		view:Refresh()
		falsy(Settings().IsOff(entry("announceChannel").control))
		ATW().Compat.api["chat.Send"] = { state = "missing" }
		view:Refresh()
		says({ "announceEnabled", "announceChannel" }, "WHY_OFF_CLIENT")
		truthy(f.announceWarn:IsShown())
		nothingLeftOut(view)
	end)

	it("says why the pool alert's size and buttons are off: Vigilwarden, the alert, the fight; and its switch, the client (M24.6)",
		function()
		local f, view = open()
		says({ "poolSize", "poolMove", "poolReset" }, "WHY_OFF_POOL")
		falsy(Settings().IsOff(entry("pool").control))
		set("account.settings.vigil.pool.enabled", true)
		view:Refresh()
		falsy(Settings().IsOff(entry("poolSize").control))
		falsy(Settings().IsOff(entry("poolMove").control))
		set("account.settings.vigil.enabled", false)
		view:Refresh()
		truthy(Settings().IsOff(entry("poolMove").control), "no window with the module off")
		eq(Why().Key("poolMove"), "WHY_OFF_VIGIL", "explain is a part of the module: with it off no line is shown")
		falsy(Settings().IsOff(entry("poolSize").control), "the size can be changed with the module off")
		set("account.settings.vigil.enabled", true)
		view:Refresh()
		Mock.combat.Enter()
		says({ "poolMove", "poolReset" }, "WHY_OFF_COMBAT")
		falsy(Settings().IsOff(entry("poolSize").control))
		Mock.combat.Leave()
		falsy(Settings().IsOff(entry("poolMove").control), "the buttons follow the fight with no redraw of the page")
		ATW().Compat.api["event.Unit"] = { state = "missing" }
		view:Refresh()
		says({ "pool" }, "WHY_OFF_CLIENT")
		truthy(f.vigilPoolWarn:IsShown())
		nothingLeftOut(view)
	end)

	it("says why the icon cannot flash: the client, then the alerts", function()
		set("account.settings.alerts.enabled", false)
		local _, view = open()
		says({ "flash" }, "WHY_OFF_ALERTS")
		nothingLeftOut(view)
		ATW().Compat.api["ui.FlashClientIcon"] = { state = "missing" }
		view:Refresh()
		says({ "flash" }, "WHY_OFF_CLIENT")
		ATW().Compat.api["ui.FlashClientIcon"] = { state = "available" }
		set("account.settings.alerts.enabled", true)
		view:Refresh()
		falsy(Settings().IsOff(entry("flash").control))
	end)

	it("says there is no profile to copy into or reset", function()
		ATW().Profiles.Active = function() return nil end
		local _, view = open()
		says({ "profileCopy", "profileReset" }, "WHY_OFF_NO_PROFILE")
		nothingLeftOut(view)
	end)

	it("counts in /atw debug what is registered, disabled and unexplained", function()
		open()
		openFeatures()
		local lines = Why().DebugLines()
		eq(#lines, 1)
		contains(lines[1], ("explain: %d controls registered,"):format(CONTROLS))
		contains(lines[1], "0 without a reason")
		local all = table.concat(ATW().Vigil.DebugLines(), "\n")
		contains(all, "part explain: on")
		contains(all, ("explain: %d controls registered"):format(CONTROLS))
	end)

	it("has its switch on the Vigilwarden card, and stops with it", function()
		local f = open()
		eq(f.vigilExplain.label:GetText(), L("VIGIL_EXPLAIN"))
		isNil(f.vigilNone, "a part is available")
		truthy(f.vigilExplain.control:IsOn(), "on by default (Q146)")
		truthy(Settings().OnDisabledHover)
		f.vigilExplain.control:Click()
		eq(AzerothThreatwardenDB.settings.vigil.explain.enabled, false)
		isNil(Settings().OnDisabledHover)
		isNil(hover(f.reload))
		f.vigilExplain.control:Click()
		truthy(hover(f.reload))
	end)

	it("stops with the module's own setting, which leaves its controls usable", function()
		local f = open()
		set("account.settings.vigil.enabled", false)
		isNil(Settings().OnDisabledHover)
		isNil(hover(f.reload))
		truthy(f.vigilExplain.control:IsEnabled())
	end)

	it("has every reason in every shipped language", function()
		local keys = { "WHY_OFF_CURSOR", "WHY_OFF_CLIENT", "VIGIL_EXPLAIN", "VIGIL_EXPLAIN_NOTE" }
		for _, list in pairs(Why().rules) do
			for _, rule in ipairs(list) do
				-- the Features page's rows say the sentence of the row, whose keys the page's own tests read
				if type(rule[1]) == "string" then keys[#keys + 1] = rule[1] end
			end
		end
		Mock.WholeLocales()
		for _, code in ipairs(Config().LANGUAGES) do
			local strings = code ~= "auto" and ATW().Locale.Strings(code)
			-- a partial file (a language someone has just started) may lack keys: they show in English (ADR 0009)
			if strings and (code == "enUS" or code == "itIT" or rawget(strings, "LANGUAGE_REVIEW") == "machine") then
				for _, key in ipairs(keys) do
					truthy(type(rawget(strings, key)) == "string" and strings[key] ~= "", code .. " " .. key)
				end
			end
		end
	end)
end)

describe("why, on read-only data", function()
	before_boot(function(M)
		on(M)
		M.saved = { AzerothThreatwardenDB = { schema = 99, settings = {}, sessions = {} } }
	end)

	it("says the saved data is read-only, before anything else", function()
		ATW().Profiles.Active = function() return nil end
		local _, view = open()
		says({ "profile", "profileAuto", "profileCopy", "profileReset", "deleteAll" }, "WHY_OFF_READ_ONLY")
		nothingLeftOut(view)
	end)
end)

describe("why, for a language with no font on this client", function()
	before_boot(function(M)
		on(M)
		M.missingFonts["Fonts\\2002.TTF"], M.missingFonts["Fonts\\2002B.TTF"] = true, true
		-- ADR 0035: Korean also has the addon's own Noto Sans KR, which must not load either
		M.missingFonts["Interface\\AddOns\\AzerothThreatwarden\\Media\\Fonts\\NotoSansKR-Regular.ttf"] = true
	end)

	it("says it on the row of the language, under its English name", function()
		local f, view = open()
		f.language:ScrollTo("koKR")
		says({ "language" }, "WHY_OFF_FONT")
		nothingLeftOut(view)
	end)
end)

-- Without the module, or with a switch off, the core adds no line, and the tooltips it had stay (EX-05).
local function silent(name, before)
	describe("no line " .. name, function()
		before_boot(before)

		it("leaves the field empty and the disabled controls silent", function()
			set("account.settings.mobs.enabled", false)
			local f = open()
			isNil(Settings().OnDisabledHover)
			isNil(hover(f.reload))
			isNil(hover(f.mobWindowAuto))
			for _, b in pairs(f.viewFocus.buttons) do deepEq(hover(b), { L("CMD_FOCUS_OFF") }) end
			eq(#Mock.errors, 0)
		end)
	end)
end

silent("with `explain` off", function(M) M.features = { vigilwarden = true } end)
silent("with `vigilwarden` off", function(M) M.features = { explain = true } end)
silent("without the module", function(M)
	on(M)
	M.addons = { [MODULE] = false }
end)
