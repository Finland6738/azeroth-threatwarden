-- UI/Settings.lua (SPEC-03 §5): the pages of the Settings window and of the panel of the game's own Settings window.
-- Every setting applies at once, except the font (complete after a restart) and the language (after /reload).

local function W() return AzerothThreatwarden.Window end
local function Config() return AzerothThreatwarden.Config end
local function Theme() return AzerothThreatwarden.Theme end
local function account() return AzerothThreatwardenDB.settings end

local function SW() return AzerothThreatwarden.SettingsWindow end

-- The Settings page of the Settings window: the view and its controls.
local function open()
	W():OpenPage("settings")
	local view = SW().View()
	return view.settings, view
end

local function icon() return LibStub("LibDBIcon-1.0"):GetMinimapButton("AzerothThreatwarden") end

-- The cards of M8 (Profile, Heatmap) have their own groups below; the others count the cards without them.
-- Written for the layout without zero-clutter (on from v0.9.0): these tests turn it off; its own groups turn it on.
before_boot(function(M)
	M.before21, M.before23 = true, true
	M.features = { rolesignals = false, zeroclutter = false, profiles = false, heatmap = false }
end)

describe("the shipped Settings page", function()
	before_boot(function(M) M.before23, M.features = false, { rolesignals = false } end)

	it("has the Profile and Heatmap cards of M8 among the others", function()
		local f = open()
		eq(#f.cards, 13)
		notNil(f.announceCard)
		notNil(f.combatCard)
		notNil(f.profileCard)
		notNil(f.heatmapCard)
		notNil(f.palette)
		eq(#Mock.errors, 0)
	end)
end)

describe("the Settings page", function()
	it("is built when the window is first opened, with the cards of SPEC-03", function()
		isNil(SW().frame, "nothing built before it is asked for")
		local f, view = open()
		eq(view.pageId, "settings")
		eq(#f.cards, 9, "read-only warning, Appearance, Language, Window, Monitor, Dungeon Focus, Alerts, Recording, Reset")
		falsy(f.cards[1]:IsShown(), "no warning on writable data")
		for i = 2, 9 do truthy(f.cards[i]:IsShown()) end
		eq(view.pager:Active(), "settings")
		eq(#Mock.errors, 0)
	end)

	it("shows the saved values", function()
		local f = open()
		eq(f.theme.control:Active(), "nebula")
		truthy(f.effects.control:IsOn())
		truthy(f.animations.control:IsOn())
		eq(f.font.control:Active(), "addon")
		eq(f.language:Selected(), "auto")
		falsy(f.lock.control:IsOn())
		eq(f.scaleBox.value:GetText(), "100%")
		truthy(f.minimap.control:IsOn())
	end)

	it("raises SETTINGS_CHANGED with the key the player changed", function()
		local seen = {}
		AzerothThreatwarden.Bus.On("SETTINGS_CHANGED", function(key) seen[#seen + 1] = key end)
		local f = open()
		f.theme.control.buttons.aurora:Click()
		f.lock.control:Click()
		deepEq(seen, { "account.settings.theme", "char.ui.locked" })
	end)

	it("follows the width of the window: one column that fills it, or two of at most 520", function()
		local f, view = open()
		eq(f.cards[2]:GetWidth(), 502, "two columns at the proportional size")
		for _, case in ipairs({ { 440, 440 }, { 640, 640 }, { 692, 340 }, { 900, 444 }, { 2000, 520 } }) do
			Mock.RunScript(view, "OnSizeChanged", case[1], 400)
			eq(f.cards[2]:GetWidth(), case[2], "at " .. case[1])
		end
	end)

	it("scrolls with the wheel and never above the top", function()
		local f = open()
		local scroll = f.page.scroll
		Mock.RunScript(scroll, "OnMouseWheel", -1)
		eq(scroll:GetVerticalScroll(), 40)
		Mock.RunScript(scroll, "OnMouseWheel", 3)
		eq(scroll:GetVerticalScroll(), 0)
	end)
end)

describe("the Appearance card", function()
	it("changes the theme at once", function()
		local f = open()
		for _, id in ipairs({ "aurora", "warden", "nebula" }) do
			f.theme.control.buttons[id]:Click()
			eq(account().theme, id)
			eq(Theme().Current(), id)
			local r, g, b = Theme().Color("bg", id)
			local sr, sg, sb = SW().frame.skin.parts.fill:GetVertexColor()
			deepEq({ sr, sg, sb }, { r, g, b }, "the window is repainted: " .. id)
		end
	end)

	it("turns the glows off and on at once", function()
		local f = open()
		local glow = SW().frame.title.logoGlow
		truthy(glow:IsShown())
		f.effects.control:Click()
		eq(account().effects, false)
		falsy(glow:IsShown())
		f.effects.control:Click()
		truthy(glow:IsShown())
	end)

	it("turns the animations off at once", function()
		local f = open()
		truthy(AzerothThreatwarden.Motion.On())
		f.animations.control:Click()
		eq(account().animations, false)
		falsy(AzerothThreatwarden.Motion.On())
	end)

	it("saves the font and says that it needs a restart", function()
		local f = open()
		f.font.control.buttons.game:Click()
		eq(account().font, "game")
		eq(Theme().fontStatus.Body, "game")
		contains(f.fontNote:GetText(), "restart")
		f.font.control.buttons.addon:Click()
		eq(account().font, "addon")
	end)

	it("follows a change made elsewhere", function()
		local f = open()
		Config():Set("account.settings.theme", "warden")
		eq(f.theme.control:Active(), "warden")
	end)
end)

-- The row of the Language list that shows `id` (scrolled into view first), or nil.
local function languageRow(list, id)
	list:ScrollTo(id)
	for _, row in ipairs(list.rows) do
		if row:IsShown() and row.choice and row.choice.id == id then return row end
	end
end

describe("the Language card", function()
	it("saves the choice, which applies after a reload", function()
		local f = open()
		falsy(f.reload:IsEnabled(), "nothing to reload yet")
		languageRow(f.language, "itIT"):Click()
		eq(account().language, "itIT")
		eq(AzerothThreatwarden.Locale.Active(), "enUS")
		truthy(f.reload:IsEnabled())
		f.reload:Click()
		eq(Mock.reloads, 1)
		Mock.Reload()
		eq(AzerothThreatwarden.Locale.Active(), "itIT")
		local after = open()
		eq(after.language:Selected(), "itIT")
		eq(after.reset:GetLabel(), "Ripristina impostazioni")
		falsy(after.reload:IsEnabled())
	end)

	it("needs no reload for the language already on screen", function()
		local f = open()
		languageRow(f.language, "enUS"):Click()
		eq(account().language, "enUS")
		falsy(f.reload:IsEnabled())
	end)
end)

describe("the Window card", function()
	it("locks the window, and follows the lock of the title bar", function()
		local f = open()
		f.lock.control:Click()
		eq(AzerothThreatwardenCharDB.ui.locked, true)
		falsy(W():Frame().grip:IsShown())
		falsy(SW().frame.grip:IsShown())
		SW().frame.title.lock:Click()
		eq(AzerothThreatwardenCharDB.ui.locked, false)
		falsy(f.lock.control:IsOn())
	end)

	it("shows the scale while the thumb moves and applies it on release", function()
		local f = open()
		local slider = f.scaleBox.slider
		Mock.RunScript(slider, "OnMouseDown", "LeftButton")
		slider:SetValue(125)
		Mock.RunScript(slider, "OnValueChanged", 125, true)
		eq(f.scaleBox.value:GetText(), "125%")
		eq(AzerothThreatwardenCharDB.ui.scale, 1)
		Mock.RunScript(slider, "OnMouseUp", "LeftButton")
		eq(AzerothThreatwardenCharDB.ui.scale, 1.25)
		eq(W():Frame():GetScale(), 1.25)
	end)

	it("applies a click on the track at once", function()
		local f = open()
		f.scaleBox.slider:SetValue(80)
		Mock.RunScript(f.scaleBox.slider, "OnValueChanged", 80, true)
		eq(AzerothThreatwardenCharDB.ui.scale, 0.8)
		eq(W():Frame():GetScale(), 0.8)
	end)

	it("hides and shows the minimap button at once", function()
		local f = open()
		truthy(icon():IsShown())
		f.minimap.control:Click()
		eq(account().minimap.hide, true)
		falsy(icon():IsShown())
		f.minimap.control:Click()
		truthy(icon():IsShown())
	end)

	it("resets the window", function()
		local f = open()
		Config():Set("char.ui.scale", 1.5)
		eq(f.scaleBox.value:GetText(), "150%")
		f.resetWindow:Click()
		eq(AzerothThreatwardenCharDB.ui.scale, 1)
		eq(f.scaleBox.value:GetText(), "100%")
		eq(f.cards[4].status:GetText(), "Window position, size and scale reset.")
		truthy(W():IsShown())
	end)
end)

describe("Reset settings", function()
	local function changeAll()
		Config():Set("account.settings.theme", "aurora")
		Config():Set("account.settings.effects", false)
		Config():Set("account.settings.minimap.hide", true)
		Config():Set("char.ui.scale", 1.5)
	end

	it("asks for a second click, then puts the account settings back", function()
		changeAll()
		local f = open()
		f.reset:Click()
		eq(account().theme, "aurora", "one click changes nothing")
		eq(f.reset:GetLabel(), "Click again to reset")
		f.reset:Click()
		eq(account().theme, "nebula")
		eq(account().effects, true)
		eq(account().minimap.hide, false)
		eq(AzerothThreatwardenCharDB.ui.scale, 1.5, "the window is not a setting of the account")
		eq(Theme().Current(), "nebula")
		eq(f.theme.control:Active(), "nebula")
		truthy(f.minimap.control:IsOn())
		eq(f.reset:GetLabel(), "Reset settings")
		eq(f.cards[9].status:GetText(), "Settings reset.")
	end)

	it("forgets the first click after a few seconds", function()
		changeAll()
		local f = open()
		f.reset:Click()
		Mock.Advance(9)
		eq(f.reset:GetLabel(), "Reset settings")
		f.reset:Click()
		eq(account().theme, "aurora")
	end)

	it("forgets the first click when the page is left", function()
		changeAll()
		local f, view = open()
		f.reset:Click()
		view.pager.buttons.about:Click()
		view.pager.buttons.settings:Click()
		f.reset:Click()
		eq(account().theme, "aurora")
	end)
end)

describe("the page selector", function()
	it("opens Info and remembers it for the character", function()
		local f, view = open()
		view.pager.buttons.about:Click()
		eq(view.pageId, "about")
		eq(AzerothThreatwardenCharDB.ui.lastPage, "about")
		falsy(view.holders.settings:IsShown())
		truthy(view.holders.about:IsShown())
		Mock.Reload()
		falsy(SW().IsShown(), "it does not open by itself")
		SW().Open()
		eq(SW().View().pageId, "about")
	end)
end)

describe("saved data of a newer version (read-only)", function()
	before_boot(function(M)
		M.saved = { AzerothThreatwardenDB = { schema = 99, settings = { theme = "aurora" } } }
	end)

	it("says so, changes nothing and writes nothing", function()
		local f = open()
		truthy(f.cards[1]:IsShown())
		contains(f.readOnly:GetText(), "newer version")
		f.theme.control.buttons.warden:Click()
		eq(f.theme.control:Active(), "aurora", "the control goes back")
		contains(f.cards[2].status:GetText(), "Not saved: your saved data is read-only.")
		truthy(f.cards[2].status:IsShown())
		f.reset:Click()
		f.reset:Click()
		eq(f.cards[9].status:GetText(), "Nothing was changed: your saved data is read-only (see /atw debug).")
		deepEq(AzerothThreatwardenDB, { schema = 99, settings = { theme = "aurora" } })
		eq(#Mock.errors, 0)
	end)
end)

describe("the panel in the game's Settings window", function()
	local function panel() return AzerothThreatwarden.Settings.panel end

	it("is registered once at login under the addon's name", function()
		eq(#Mock.settingsCategories, 1)
		eq(Mock.settingsCategories[1].name, "Azeroth Threatwarden")
		eq(Mock.settingsCategories[1].frame, panel())
		truthy(AzerothThreatwarden.Settings.RegisterPanel())
		eq(#Mock.settingsCategories, 1)
		isNil(panel().view, "built the first time it is shown")
	end)

	it("shows the same page, and a change in one shows in the other", function()
		local f = open()
		panel():Show()
		local other = panel().view.settings
		notNil(other)
		other.theme.control.buttons.warden:Click()
		eq(Theme().Current(), "warden")
		eq(f.theme.control:Active(), "warden")
		other.lock.control:Click()
		truthy(f.lock.control:IsOn())
	end)

	it("does not change the page the window remembers", function()
		panel():Show()
		panel().view.pager.buttons.about:Click()
		eq(AzerothThreatwardenCharDB.ui.lastPage, "settings")
	end)

	it("is reported by /atw debug", function()
		contains(AzerothThreatwarden.Diagnostics.Report(), "game settings panel: registered")
	end)
end)

describe("a client without the game's Settings window", function()
	before_boot(function(M) M.Remove("Settings.RegisterCanvasLayoutCategory") end)

	it("keeps the tab and says so in the report", function()
		local ok, why = AzerothThreatwarden.Settings.RegisterPanel()
		falsy(ok)
		eq(why, "unavailable")
		eq(#Mock.settingsCategories, 0)
		contains(AzerothThreatwarden.Diagnostics.Report(), "game settings panel: unavailable")
		open()
		eq(#Mock.errors, 0)
	end)
end)

describe("a client whose Settings window refuses the panel", function()
	before_boot(function(M)
		M.OnFilesLoaded(function() Settings.RegisterAddOnCategory = function() error("refused") end end)
	end)

	it("does not fail the login", function()
		eq(AzerothThreatwarden.Settings.panelStatus, "failed")
		contains(AzerothThreatwarden.Diagnostics.Report(), "game settings panel: failed")
	end)
end)

describe("a client without a reload function", function()
	before_boot(function(M) M.Remove("C_UI.Reload"); M.Remove("ReloadUI") end)   -- neither of the two the client has

	it("says no, without an error", function()
		falsy(AzerothThreatwarden.Compat.Reload())
		eq(#Mock.errors, 0)
	end)
end)

describe("the Monitor card (SPEC-03 §5)", function()
	before_boot(function(M) M.features = { rolesignals = false, zeroclutter = false, monitor = true, multitarget = false, profiles = false, heatmap = false } end)

	local function monitor() return account().monitor end

	-- The player moves a thumb and releases it.
	local function slide(box, value)
		Mock.RunScript(box.slider, "OnMouseDown", "LeftButton")
		box.slider:SetValue(value)
		Mock.RunScript(box.slider, "OnMouseUp", "LeftButton")
	end

	it("is there only while the monitor is switched on", function()
		local f = open()
		eq(#f.cards, 8, "Monitor, Alerts, Recording and Reset")
		truthy(f.cards[5]:IsShown())
		notNil(f.warning)
		boot(function(M) M.features = { rolesignals = false, zeroclutter = false, monitor = false, alerts = false, coach = false, recording = false,
			multitarget = false, profiles = false, heatmap = false } end)
		local off = open()
		eq(#off.cards, 5)
		isNil(off.warning)
	end)

	it("shows the saved values", function()
		local f = open()
		eq(f.warning.value:GetText(), "82%")
		eq(f.danger.value:GetText(), "91%")
		eq(f.rate.value:GetText(), "5 Hz")
		eq(f.maxUnits.value:GetText(), "40")
		eq(f.show:Active(), "auto")
		eq(f.sort:Selected(), "relative")
		falsy(f.pinSelf.control:IsOn())
		truthy(f.follow.control:IsOn())
		eq(f.demo:GetLabel(), "Start the demo")
		eq(#Mock.errors, 0)
	end)

	it("writes every key", function()
		local seen = {}
		AzerothThreatwarden.Bus.On("SETTINGS_CHANGED", function(key) seen[#seen + 1] = key end)
		local f = open()
		slide(f.warning, 70)
		slide(f.danger, 90)
		slide(f.rate, 8)
		slide(f.maxUnits, 20)
		f.show.buttons.manual:Click()
		f.sort:Select("risk")
		f.pinSelf.control:Click()
		f.follow.control:Click()
		deepEq(monitor(), { warning = 70, danger = 90, rate = 8, maxUnits = 20, show = "manual", hideDelay = 10,
			sort = "risk", pinSelf = true, followTargetOfTarget = false })
		deepEq({ Mock.ns.ThreatState.Thresholds() }, { 70, 90 })
		eq(Mock.ns.ThreatScanner.Rate(), 8)
		eq(Mock.ns.ThreatScanner.MaxUnits(), 20)
		eq(Mock.ns.ThreatList.Sort(), "risk")
		truthy(Mock.ns.ThreatList.PinSelf())
		eq(f.warning.value:GetText(), "70%")
		eq(#seen, 8)
		eq(seen[1], "account.settings.monitor.thresholds")
		eq(seen[3], "account.settings.monitor.rate")
		eq(#Mock.errors, 0)
	end)

	it("saves a slider when it is released, not while it moves", function()
		local f = open()
		Mock.RunScript(f.rate.slider, "OnMouseDown", "LeftButton")
		f.rate.slider:SetValue(9)
		Mock.RunScript(f.rate.slider, "OnValueChanged", 9, true)
		eq(monitor().rate, 5)
		eq(f.rate.value:GetText(), "9 Hz")
		Mock.RunScript(f.rate.slider, "OnMouseUp", "LeftButton")
		eq(monitor().rate, 9)
		Mock.RunScript(f.maxUnits.slider, "OnValueChanged", 15, true)
	end)

	it("pushes the other threshold so that the gap stays", function()
		local f = open()
		slide(f.warning, 93)
		eq(monitor().warning, 93)
		eq(monitor().danger, 98)
		eq(f.danger.value:GetText(), "98%")
		slide(f.danger, 60)
		eq(monitor().warning, 55)
		eq(monitor().danger, 60)
		eq(f.warning.value:GetText(), "55%")
		slide(f.warning, 99)
		eq(monitor().warning, 95, "the highest warning that leaves danger room")
		eq(monitor().danger, 100)
		slide(f.danger, 100)
		eq(monitor().warning, 95)
		eq(#Mock.errors, 0)
	end)

	it("follows a change made elsewhere (the list's header, Reset settings)", function()
		local f = open()
		Mock.ns.ThreatList.SetSort("change")
		eq(monitor().sort, "change", "saved from schema 2 on")
		eq(f.sort:Selected(), "change")
		Mock.ns.ThreatList.SetPinSelf(true)
		truthy(f.pinSelf.control:IsOn())
		Config():Set("account.settings.monitor.rate", 3)
		eq(f.rate.value:GetText(), "3 Hz")
		f.reset:Click()
		f.reset:Click()
		eq(f.sort:Selected(), "relative")
		eq(f.rate.value:GetText(), "5 Hz")
		falsy(f.pinSelf.control:IsOn())
	end)

	it("starts and stops the demo", function()
		local f = open()
		f.demo:Click()
		truthy(Mock.ns.Demo.IsActive())
		eq(account().lastTab, nil)
		eq(AzerothThreatwardenCharDB.ui.lastTab, "monitor")
		truthy(SW().IsShown(), "the Monitor shows the demo beside Settings")
		eq(f.demo:GetLabel(), "Stop the demo")
		f.demo:Click()
		falsy(Mock.ns.Demo.IsActive())
		eq(f.demo:GetLabel(), "Start the demo")
	end)

	it("changes nothing on read-only data, and says why", function()
		boot(function(M)
			M.features = { rolesignals = false, zeroclutter = false, monitor = true, multitarget = false, profiles = false, heatmap = false }
			M.saved = { AzerothThreatwardenDB = { schema = 99 } }
		end)
		local f = open()
		slide(f.warning, 60)
		contains(f.cards[5].status:GetText(), "Not saved")
		eq(f.warning.value:GetText(), "82%")
		f.show.buttons.always:Click()
		eq(f.show:Active(), "auto")
		f.pinSelf.control:Click()
		falsy(f.pinSelf.control:IsOn())
	end)

	it("says in the Reset card that the monitor settings go back too", function()
		local f = open()
		local text = {}
		for _, it in ipairs(f.cards[8].items) do
			if it.region.GetText then text[#text + 1] = it.region:GetText() end
		end
		contains(table.concat(text, "\n"), "the monitor, the alerts, the Coach and the recording settings back to the defaults")
	end)

	it("is in Italian on an Italian client", function()
		boot(function(M) M.features = { rolesignals = false, zeroclutter = false, monitor = true, multitarget = false, profiles = false,
			heatmap = false }; M.player.locale = "itIT" end)
		local f = open()
		eq(f.demo:GetLabel(), "Avvia la demo")
		eq(f.show.buttons.always.label:GetText(), "Sempre")
		eq(f.rate.value:GetText(), "5 Hz")
		eq(#Mock.errors, 0)
	end)
end)

-- The Alerts card (SPEC-04 §4.2, §1.6; M3.5): only with the `alerts` switch, its Coach switch only with `coach`.
local function alertsAccount() return AzerothThreatwardenDB.settings.alerts end

describe("the Alerts card with the switches off (ADR 0014)", function()
	before_boot(function(M) M.features = { rolesignals = false, zeroclutter = false, monitor = true, alerts = false, coach = false, recording = false,
		multitarget = false, profiles = false, heatmap = false } end)

	it("is not there, and Reset says nothing of it", function()
		local f = open()
		eq(#f.cards, 6)
		isNil(f.alertsCard)
		isNil(f.cooldown)
		isNil(f.coach)
		isNil(f.native)
		falsy(f.cards[6].items[2].region:GetText():find("Coach", 1, true))
	end)

	it("is not there with the Coach's switch alone", function()
		boot(function(M) M.features = { rolesignals = false, zeroclutter = false, monitor = true, alerts = false, coach = true, recording = false,
			multitarget = false, profiles = false, heatmap = false } end)
		local f = open()
		isNil(f.alertsCard)
		isNil(f.coach)
	end)
end)

describe("the Alerts card", function()
	before_boot(function(M) M.features = { rolesignals = false, zeroclutter = false, monitor = true, alerts = true, coach = true, recording = false,
		multitarget = false, profiles = false, heatmap = false } end)

	it("stands after Monitor and before Reset", function()
		local f = open()
		eq(#f.cards, 7)
		eq(f.cards[5], f.monitorCard)
		eq(f.cards[6], f.alertsCard)
		truthy(f.alertsCard:IsShown())
		contains(f.cards[7].items[2].region:GetText(), "alerts and Coach")
	end)

	it("shows the defaults", function()
		local f = open()
		truthy(f.alertsEnabled.control:IsOn())
		truthy(f.alertsWindow.control:IsOn())
		truthy(f.alertsVisual.control:IsOn())
		falsy(f.alertsSound.control:IsOn())
		eq(f.cooldown.value:GetText(), "8 s")
		eq(f.others:Active(), "tank")
		truthy(f.alertsPet.control:IsOn())
		truthy(f.coach.control:IsOn())
		eq(f.thresholds:GetText(), "Alerts follow the monitor's thresholds: Warning 82 %, Danger 91 %.")
	end)

	it("saves every control at once", function()
		local seen = {}
		AzerothThreatwarden.Bus.On("SETTINGS_CHANGED", function(key) seen[#seen + 1] = key end)
		local f = open()
		f.alertsWindow.control:Click()
		f.alertsVisual.control:Click()
		f.alertsSound.control:Click()
		f.others.buttons.never:Click()
		f.alertsPet.control:Click()
		f.coach.control:Click()
		f.alertsEnabled.control:Click()
		local a = alertsAccount()
		eq(a.window, false)
		eq(a.visual, false)
		eq(a.sound, true)
		eq(a.others, "never")
		eq(a.pet, false)
		eq(a.enabled, false)
		eq(AzerothThreatwardenDB.settings.coach.enabled, false)
		eq(#seen, 7)
		contains(seen, "account.settings.coach.enabled")
		eq(#Mock.errors, 0)
	end)

	it("applies at once to the alerts, the strip and the Coach", function()
		local f = open()
		f.alertsSound.control:Click()
		contains(table.concat(Mock.ns.Alerts.DebugLines(), "\n"), "sound yes")
		contains(table.concat(Mock.ns.Alerts.DebugLines(), "\n"), "scanner wanted: yes")
		f.coach.control:Click()
		falsy(Mock.ns.Coach.Enabled())
		truthy(Mock.ns.CoachStrip.Present(), "the alerts keep the strip")
		f.alertsEnabled.control:Click()
		falsy(Mock.ns.CoachStrip.Present())
		contains(table.concat(Mock.ns.Alerts.DebugLines(), "\n"), "scanner wanted: no")
		eq(Mock.ns.Alerts.ToggleMute(), "disabled")
	end)

	it("keeps the channels on screen but inactive while the alerts are off", function()
		local f = open()
		f.alertsEnabled.control:Click()
		for _, row in ipairs({ f.alertsWindow, f.alertsVisual, f.alertsSound }) do
			truthy(row:IsShown())
			falsy(row.control:IsEnabled())
			row.control:Click()
		end
		eq(alertsAccount().window, true)
		eq(alertsAccount().sound, false)
		f.alertsEnabled.control:Click()
		truthy(f.alertsWindow.control:IsEnabled())
	end)

	it("saves the cooldown when the slider is released", function()
		local f = open()
		Mock.RunScript(f.cooldown.slider, "OnMouseDown")
		f.cooldown.slider:SetValue(20)
		Mock.RunScript(f.cooldown.slider, "OnValueChanged", 20, true)
		eq(alertsAccount().cooldown, 8)
		eq(f.cooldown.value:GetText(), "20 s")
		Mock.RunScript(f.cooldown.slider, "OnMouseUp")
		eq(alertsAccount().cooldown, 20)
		eq(Mock.ns.Alerts.Cooldown(), 20)
	end)

	it("follows the monitor's thresholds and goes to their card", function()
		local f, view = open()
		Mock.RunScript(view, "OnSizeChanged", 440, 400)   -- one column: the cards one under the other
		Config():SetThresholds(70, 90)
		contains(f.thresholds:GetText(), "Warning 70 %, Danger 90 %")
		Mock.RunScript(f.page.scroll, "OnMouseWheel", -100)
		local low = f.page.scroll:GetVerticalScroll()
		f.toMonitor:Click()
		local expected = 0
		for i = 2, 4 do expected = expected + f.cards[i]:GetHeight() + Mock.ns.Settings.CARD_GAP end
		eq(f.page.scroll:GetVerticalScroll(), math.min(expected, low))
	end)

	it("follows Reset settings", function()
		local f = open()
		f.alertsSound.control:Click()
		f.others.buttons.always:Click()
		f.coach.control:Click()
		f.reset:Click()
		f.reset:Click()
		falsy(f.alertsSound.control:IsOn())
		eq(f.others:Active(), "tank")
		truthy(f.coach.control:IsOn())
	end)

	it("has no Coach switch with the `coach` switch off", function()
		boot(function(M) M.features = { rolesignals = false, zeroclutter = false, monitor = true, alerts = true, coach = false, multitarget = false,
			profiles = false, heatmap = false } end)
		local f = open()
		truthy(f.alertsCard)
		isNil(f.coach)
	end)

	it("says it in Italian", function()
		boot(function(M) M.player.locale = "itIT" end)
		local f = open()
		eq(f.thresholds:GetText(), "Gli avvisi seguono le soglie del monitor: Attenzione 82 %, Pericolo 91 %.")
		eq(f.alertsEnabled.label:GetText(), "Mostra gli avvisi")
		eq(f.others.buttons.never.label:GetText(), "Mai")
		eq(#Mock.errors, 0)
	end)
end)

describe("the note of the game's own threat warning (ALR-03)", function()
	before_boot(function(M) M.features = { rolesignals = false, zeroclutter = false, monitor = true, alerts = true, multitarget = false, profiles = false,
		heatmap = false } end)

	it("shows while the client says the warning is on, read when the card shows and entering the world", function()
		Mock.threat.SetWarning(false)
		local f = open()
		falsy(f.native:IsShown())
		Mock.threat.SetWarning(true)
		Mock.Fire("PLAYER_ENTERING_WORLD", false, false)
		truthy(f.native:IsShown())
		contains(f.native:GetText(), "two warnings")
		Mock.threat.SetWarning(false)
		SW().Close()
		SW().Open()
		falsy(f.native:IsShown())
	end)

	it("says nothing when the function is missing, fails or answers something else", function()
		for _, answer in ipairs({ false, function() error("restricted") end, function() return "yes" end,
			function() return nil end }) do
			Mock.threat.SetWarning(true)
			IsThreatWarningEnabled = answer or nil
			local f, view = open()
			view:Refresh()
			falsy(f.native:IsShown())
			eq(#Mock.errors, 0)
		end
	end)

	it("never changes the game's setting or the addon's", function()
		Mock.threat.SetWarning(true)
		open()
		truthy(IsThreatWarningEnabled())
		eq(alertsAccount().enabled, true)
	end)
end)

-- The reason of a refused write is a word of the code, never shown (#184).
describe("why a change was not saved, in words of the language (#184)", function()
	before_boot(function(M)
		M.features = { rolesignals = false, zeroclutter = false, monitor = true, recording = true, reports = true,
			profiles = true, heatmap = false }
	end)

	it("says read-only in Italian", function()
		boot(function(M)
			M.player.locale = "itIT"
			M.saved = { AzerothThreatwardenDB = { schema = 99, settings = { theme = "aurora" } } }
		end)
		local f = open()
		f.theme.control.buttons.warden:Click()
		eq(f.cards[2].status:GetText(), "Non salvato: i dati salvati sono in sola lettura.")
	end)

	it("says only Not saved for every other reason, on every card that writes", function()
		local f = open()
		local refuse = function() return false, "parent missing" end
		local ns = Mock.ns
		ns.Config.Set = refuse
		f.theme.control.buttons.warden:Click()
		eq(f.cards[2].status:GetText(), "Not saved.")
		ns.Profiles.Switch = refuse
		f.profile.buttons.tank:Click()
		eq(f.profileCard.status:GetText(), "Not saved.")
		f.profileCard.status:SetText("")
		ns.Profiles.SetAuto = function() return false, "not loaded" end
		f.profileAuto.control:Click()
		eq(f.profileCard.status:GetText(), "Not saved.")
		ns.Storage.List = function() return { { id = "x", started = 1767225600, dur = 100, bytes = 2048 } } end
		ns.Storage.DeleteMany = function() return false, "off" end
		f.deleteAll:Enable()
		f.deleteAll:Click()
		Mock.Advance(0.6)
		ns.DeleteBox.Frame(ns.SettingsWindow.frame).confirm:Click()
		eq(f.recordingCard.status:GetText(), "Not saved.")
		eq(#Mock.errors, 0)
	end)
end)

describe("the Alerts card on read-only data", function()
	before_boot(function(M)
		M.features = { rolesignals = false, zeroclutter = false, monitor = true, alerts = true, coach = true, multitarget = false, profiles = false,
			heatmap = false }
		M.saved = { AzerothThreatwardenDB = { schema = 99, settings = {} } }
	end)

	it("goes back and says that nothing was saved", function()
		local f = open()
		f.alertsSound.control:Click()
		falsy(f.alertsSound.control:IsOn())
		contains(f.alertsCard.status:GetText(), "Not saved: your saved data is read-only.")
		deepEq(AzerothThreatwardenDB, { schema = 99, settings = {} })
	end)
end)

describe("the Recording card (SPEC-05 §3.6)", function()
	before_boot(function(M)
		M.features = { rolesignals = false, zeroclutter = false, monitor = true, alerts = true, coach = true, recording = true, reports = true,
			multitarget = false, profiles = false, heatmap = false }
	end)

	local function recording() return account().recording end

	local function addSessions(n)
		local S, St = Mock.ns.Session, Mock.ns.Storage
		for i = 1, n do
			local s = S.New{ id = "c-" .. i, started = 1767225600 + i, rec = {} }
			S.AddUnit(s, { name = "Testchar", token = "player", me = true }, 0)
			S.AddEvent(s, 0, "C", 0, 0, 0, "1")
			S.AddRow(s, 10, 0, 1, nil, "S")
			S.Join(s)
			s.state, s.ended, s.dur, s.fight = "complete", "combat", 100, 100
			St.Add(s)
			St.Closed(s, true)
		end
	end

	local function slide(box, value)
		Mock.RunScript(box.slider, "OnMouseDown")
		box.slider:SetValue(value)
		Mock.RunScript(box.slider, "OnMouseUp")
	end

	it("comes after Alerts and before Reset, with the saved values", function()
		local f = open()
		eq(#f.cards, 8)
		eq(f.cards[7], f.recordingCard)
		truthy(f.recording.control:IsOn())
		eq(f.when:Active(), "group")
		eq(f.recordingRate.value:GetText(), "2 Hz")
		eq(f.rate.value:GetText(), "5 Hz", "the Monitor card keeps its own rate")
		eq(f.maxSessions.value:GetText(), "25")
		eq(f.maxKB.value:GetText(), "2 MB")
		truthy(f.notice.control:IsOn(), "on by default (M8.4b)")
		matches(f.usage:GetText(), "^0 recordings · about 0 KB of 2 MB %(estimated%)$")
		contains(f.cards[8].items[2].region:GetText(), "Recordings are not deleted here.")
	end)

	it("writes every control at once", function()
		local f = open()
		f.recording.control:Click()
		eq(recording().enabled, false)
		f.when.buttons.always:Click()
		eq(recording().when, "always")
		slide(f.recordingRate, 4)
		eq(recording().rate, 4)
		eq(account().monitor.rate, 5, "the Monitor card's rate is another control")
		slide(f.maxKB, 700)
		eq(recording().maxKB, 512, "steps of 0.5 MB")
		eq(f.maxKB.value:GetText(), "512 KB")
		slide(f.maxKB, 1536)
		eq(f.maxKB.value:GetText(), "1.5 MB")
		f.notice.control:Click()
		eq(recording().notice, false)
		f.notice.control:Click()
		eq(recording().notice, true)
	end)

	it("prunes at once when a limit drops and follows the store", function()
		addSessions(8)
		local f = open()
		contains(f.usage:GetText(), "8 recordings")
		slide(f.maxSessions, 5)
		eq(#AzerothThreatwardenDB.sessions, 5)
		contains(f.usage:GetText(), "5 recordings")
	end)

	local function dialog() return Mock.ns.DeleteBox.Frame(Mock.ns.SettingsWindow.frame) end

	it("deletes all after the dialog only, and they stay deleted after a /reload", function()
		addSessions(3)
		local f = open()
		f.deleteAll:Click()
		eq(dialog().title:GetText(), "Delete all 3 recordings?")
		dialog().confirm:Click()
		eq(#AzerothThreatwardenDB.sessions, 3, "the second click of a double click deletes nothing")
		Mock.Advance(0.6)
		dialog().confirm:Click()
		eq(#AzerothThreatwardenDB.sessions, 0)
		falsy(dialog():IsShown())
		eq(f.recordingCard.status:GetText(), "3 recordings deleted")
		contains(f.usage:GetText(), "0 recordings")
		Mock.Reload()
		eq(#AzerothThreatwardenDB.sessions, 0)
	end)

	it("deletes nothing on Cancel, and says so when there is nothing to delete", function()
		local f = open()
		f.deleteAll:Click()
		eq(f.recordingCard.status:GetText(), "No recordings yet")
		addSessions(1)
		f.deleteAll:Click()
		dialog().cancel:Click()
		falsy(dialog():IsShown())
		eq(#AzerothThreatwardenDB.sessions, 1)
	end)

	it("says Not saved and deletes nothing on read-only data", function()
		T.boot(function(M)
			M.features = { rolesignals = false, zeroclutter = false, monitor = true, recording = true, reports = true, multitarget = false, profiles = false,
				heatmap = false }
			M.saved = { AzerothThreatwardenDB = { schema = 99, sessions = {} } }
		end)
		local f = open()
		f.when.buttons.always:Click()
		contains(f.recordingCard.status:GetText(), "Not saved")
		falsy(f.deleteAll:IsEnabled())
		eq(#Mock.errors, 0)
	end)
end)

describe("with the `recording` switch off", function()
	before_boot(function(M) M.features = { rolesignals = false, zeroclutter = false, monitor = true, alerts = true, recording = false, reports = true,
		multitarget = false, profiles = false, heatmap = false } end)
	it("has no Recording card", function()
		local f = open()
		isNil(f.recordingCard)
		isNil(f.recording)
		eq(#f.cards, 7)
	end)
end)

describe("Alerts about other mobs in the Alerts card (SPEC-07 §2.6, M7.4)", function()
	before_boot(function(M) M.features = { rolesignals = false, zeroclutter = false, monitor = true, alerts = true, multitarget = true, profiles = false,
		heatmap = false } end)

	local function alertsOf() return AzerothThreatwardenDB.settings.alerts end

	it("is off by default and saves alerts.onlyTarget the other way round", function()
		local f = open()
		falsy(f.alertsMobs.control:IsOn(), "only the target by default (Q26)")
		eq(f.alertsMobs.label:GetText(), "Alerts about other mobs")
		f.alertsMobs.control:Click()
		eq(alertsOf().onlyTarget, false)
		truthy(f.alertsMobs.control:IsOn())
		f.alertsMobs.control:Click()
		eq(alertsOf().onlyTarget, true)
		falsy(f.alertsMobs.control:IsOn())
		eq(#Mock.errors, 0)
	end)

	it("shows the saved value and is inactive while the alerts are off", function()
		truthy(Mock.ns.Config:Set("account.settings.alerts.onlyTarget", false))
		local f = open()
		truthy(f.alertsMobs.control:IsOn())
		f.alertsEnabled.control:Click()
		falsy(f.alertsMobs.control:IsEnabled())
		f.alertsMobs.control:Click()
		eq(alertsOf().onlyTarget, false)
	end)

	it("is absent with the multitarget switch off", function()
		boot(function(M) M.features = { rolesignals = false, zeroclutter = false, monitor = true, alerts = true, multitarget = false, profiles = false,
			heatmap = false } end)
		local f = open()
		notNil(f.alertsCard)
		isNil(f.alertsMobs)
	end)

	it("speaks Italian", function()
		truthy(Mock.ns.Config:Set("account.settings.language", "itIT"))
		Mock.Reload()
		local f = open()
		eq(f.alertsMobs.label:GetText(), "Avvisi sugli altri nemici")
	end)
end)

describe("the Dungeon Focus card (SPEC-07 §2.6)", function()
	before_boot(function(M) M.features = { rolesignals = false, zeroclutter = false, monitor = true, alerts = true, multitarget = true, profiles = false,
		heatmap = false } end)

	it("is there with the switch, after Monitor and before Alerts", function()
		local f = open()
		local at = {}
		for i, card in ipairs(f.cards) do at[card] = i end
		eq(at[f.focusCard], at[f.monitorCard] + 1)
		eq(at[f.alertsCard], at[f.focusCard] + 1)
	end)

	it("shows the saved values and writes them", function()
		local f = open()
		truthy(f.mobsEnabled.control:IsOn())
		truthy(f.mobsNameplates.control:IsOn())
		eq(f.mobsMax.value:GetText(), "8")
		f.mobsEnabled.control:Click()
		eq(account().mobs.enabled, false)
		f.mobsNameplates.control:Click()
		eq(account().mobs.nameplates, false)
		Mock.RunScript(f.mobsMax.slider, "OnMouseDown")
		f.mobsMax.slider:SetValue(11)
		Mock.RunScript(f.mobsMax.slider, "OnMouseUp")
		eq(account().mobs.max, 11)
		eq(#Mock.errors, 0)
	end)

	it("is absent with the switch off", function()
		boot(function(M) M.features = { rolesignals = false, zeroclutter = false, monitor = true, multitarget = false, profiles = false, heatmap = false } end)
		local f = open()
		isNil(f.focusCard)
		isNil(f.mobsMax)
	end)
end)

describe("the Profile card (SPEC-07 §4.6)", function()
	before_boot(function(M) M.features = { rolesignals = false, zeroclutter = false, profiles = true, heatmap = false } end)
	local function char() return AzerothThreatwardenCharDB.profile end
	local function role(r)
		Mock.player.role = r
		Mock.Fire("PLAYER_ROLES_ASSIGNED")
	end

	it("comes right after Appearance and Language, before Window", function()
		local f = open()
		eq(#f.cards, 10)
		eq(f.cards[4], f.profileCard)
		truthy(f.profileCard:IsShown())
		eq(f.cards[3]:GetHeight() > 0, true)
		eq(#Mock.errors, 0)
	end)

	it("shows the active profile with role icons and words, and where it comes from", function()
		local f = open()
		eq(f.profile:Active(), "damager")
		matches(f.profile.buttons.tank.label:GetText(), "^|T.-|t Tank$")
		matches(f.profile.buttons.damager.label:GetText(), "|t Damage$")
		eq(f.profileSource:GetText(), "The first profile, until a group gives you a role.")
		eq(f.profileRole:GetText(), "No group role: using Damage")
		truthy(f.profileAuto.control:IsOn())
		eq(f.profileWait:IsShown(), false)
	end)

	it("a click chooses a profile by hand and the cards below show its values", function()
		local seen = {}
		AzerothThreatwarden.Bus.On("SETTINGS_CHANGED", function(key) seen[#seen + 1] = key end)
		local f = open()
		f.profile.buttons.tank:Click()
		eq(char().active, "tank")
		eq(f.profile:Active(), "tank")
		eq(f.profileSource:GetText(), "Chosen by you.")
		eq(account().monitor.pinSelf, false)
		deepEq(seen, { "char.profile.active" })
	end)

	it("follows the role read and says it, or why it cannot be read", function()
		local f = open()
		role("HEALER")
		eq(f.profile:Active(), "healer")
		eq(f.profileRole:GetText(), "Group role: Healer (detected)")
		eq(f.profileSource:GetText(), "Chosen from your group role.")
		role("NONE")
		eq(f.profileRole:GetText(), "No group role: using Healer")
		UnitGroupRolesAssigned = function() return Mock.Secret("string") end
		Mock.Fire("PLAYER_ROLES_ASSIGNED")
		eq(f.profileRole:GetText(), "Your group role cannot be read here.")
		eq(f.profile:Active(), "healer")
	end)

	it("Follow my group role turns the automatic choice off and on", function()
		role("TANK")
		local f = open()
		f.profileAuto.control:Click()
		eq(char().auto, false)
		f.profile.buttons.damager:Click()
		role("HEALER")
		eq(f.profile:Active(), "damager")
		f.profileAuto.control:Click()
		eq(char().auto, true)
		eq(f.profile:Active(), "healer")
	end)

	it("Copy from offers the other two profiles and asks again before copying", function()
		Mock.ns.Config:SetProfileValues("healer", { ["alerts.cooldown"] = 20 })
		local f = open()
		f.profileCopy:Click()
		local menu = AzerothThreatwarden.Widgets.Menu.frame
		truthy(menu:IsShown())
		eq(menu.rows[1].label:GetText(), "Tank")
		eq(menu.rows[2].label:GetText(), "Healer")
		falsy(menu.rows[3] and menu.rows[3]:IsShown())
		menu.rows[2]:Click()
		eq(f.profileCopy:GetLabel(), "Click again to copy from Healer")
		eq(account().alerts.cooldown, 8, "nothing copied yet")
		f.profileCopy:Click()
		eq(account().alerts.cooldown, 20)
		eq(AzerothThreatwardenDB.profiles.damager.alerts.cooldown, 20)
		eq(f.profileCopy:GetLabel(), "Copy from…")
		eq(f.profileCard.status:GetText(), "Copied from Healer.")
		f.profileCopy:Click()
		menu.rows[1]:Click()
		Mock.Advance(9)
		eq(f.profileCopy:GetLabel(), "Copy from…", "the choice is forgotten after a few seconds")
	end)

	it("Reset to preset asks twice and puts only the active profile back", function()
		Mock.ns.Config:Set("account.settings.alerts.cooldown", 15)
		Mock.ns.Config:SetProfileValues("tank", { ["alerts.cooldown"] = 20 })
		local f = open()
		f.profileReset:Click()
		eq(f.profileReset:GetLabel(), "Click again to reset the profile")
		eq(account().alerts.cooldown, 15)
		f.profileReset:Click()
		eq(account().alerts.cooldown, 8)
		eq(AzerothThreatwardenDB.profiles.tank.alerts.cooldown, 20)
		eq(f.profileCard.status:GetText(), "The profile is back to its preset.")
	end)

	it("says that a switch in combat applies after the fight", function()
		local f = open()
		local pull = Fight.new{ mobs = { { key = "boss", tokens = { "target" } } } }
		pull:at(0):start()
		pull:at(1):call(function()
			f.profile.buttons.tank:Click()
			eq(char().active, "damager")
			truthy(f.profileWait:IsShown())
			eq(f.profileWait:GetText(), "Applies after combat.")
		end)
		pull:at(2):stop()
		pull:finish()
		Mock.Advance(0.02, 0.02)      -- the frame after the end of the fight (M23.2)
		eq(char().active, "tank")
		eq(f.profile:Active(), "tank")
		falsy(f.profileWait:IsShown())
	end)

	it("Reset settings with the profiles says so and keeps the other two profiles", function()
		Mock.ns.Config:SetProfileValues("tank", { ["alerts.cooldown"] = 20 })
		Mock.ns.Config:Set("account.settings.alerts.cooldown", 15)
		local f = open()
		f.reset:Click()
		f.reset:Click()
		eq(account().alerts.cooldown, 8)
		eq(AzerothThreatwardenDB.profiles.tank.alerts.cooldown, 20)
		local texts = {}
		for _, region in ipairs({ f.cards[#f.cards]:GetRegions() }) do
			if region.GetText then texts[#texts + 1] = region:GetText() or "" end
		end
		contains(table.concat(texts, "\n"), "the active profile back to its preset")
	end)

	it("on read-only data is locked and says why", function()
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 10 } } end)
		local f = open()
		eq(f.profileWait:GetText(), "Profiles do not change while your saved data is read-only.")
		falsy(f.profileCopy:IsEnabled())
		falsy(f.profileReset:IsEnabled())
		f.profile.buttons.tank:Click()
		isNil(char().active)
	end)

	it("is not there with the switch off", function()
		boot(function(M) M.features = { rolesignals = false, zeroclutter = false, profiles = false, heatmap = false } end)
		local f = open()
		eq(#f.cards, 9)
		isNil(f.profileCard)
	end)
end)

describe("the Heatmap card (SPEC-07 §3.5, M8.3)", function()
	before_boot(function(M) M.features = { rolesignals = false, zeroclutter = false, monitor = true, alerts = true, multitarget = true, heatmap = true,
		profiles = false } end)

	it("is there with the switch, after Dungeon Focus and before Alerts", function()
		local f = open()
		local at = {}
		for i, card in ipairs(f.cards) do at[card] = i end
		notNil(f.heatmapCard)
		eq(at[f.heatmapCard], at[f.focusCard] + 1)
		eq(at[f.alertsCard], at[f.heatmapCard] + 1)
		eq(f.heatmapCard.items[1].region:GetText(), "Heatmap")
		eq(#Mock.errors, 0)
	end)

	it("shows the defaults (rows on, raid frames off) and says the risk of the raid frames", function()
		local f = open()
		truthy(f.heatRows.control:IsOn())
		falsy(f.heatRaid.control:IsOn())
		eq(f.heatRows.label:GetText(), "Colour the monitor rows")
		eq(f.heatRaid.label:GetText(), "Mark the game's raid frames")
		local texts = {}
		for _, it in ipairs(f.heatmapCard.items) do
			if it.region.GetText then texts[#texts + 1] = it.region:GetText() or "" end
		end
		contains(table.concat(texts, "\n"), "Draws on top of the game's own party and raid frames, without changing them. "
			.. "Turn it off if the game reports a problem with an addon.")
		falsy(f.heatFound:IsShown(), "nothing found while it is off")
	end)

	it("writes both settings, and says what the overlay found", function()
		local f = open()
		f.heatRows.control:Click()
		eq(account().heatmap.rows, false)
		f.heatRaid.control:Click()
		eq(account().heatmap.raidFrames, true)
		truthy(f.heatFound:IsShown())
		eq(f.heatFound:GetText(), "The game's raid frames are not shown")
		Mock.raidFrames.Party({ "player", "party1" })
		Mock.Fire("COMPACT_UNIT_FRAME_PROFILES_LOADED")
		eq(f.heatFound:GetText(), "Raid frames found: 2")
		for i = 1, 2 do Mock.raidFrames.Get("CompactPartyFrameMember" .. i).mode = "secret" end
		Mock.Fire("COMPACT_UNIT_FRAME_PROFILES_LOADED")
		eq(f.heatFound:GetText(), "The game's raid frames cannot be read here.")
		f.heatRaid.control:Click()
		eq(account().heatmap.raidFrames, false)
		falsy(f.heatFound:IsShown())
		eq(#Mock.raidFrames.log, 0)
	end)

	it("says when the marks wait for the end of a fight", function()
		Mock.raidFrames.Party({ "player" })
		local f = open()
		f.heatRaid.control:Click()
		falsy(f.heatSuspended:IsShown())
		Mock.combat.Enter()
		Mock.Fire("GROUP_ROSTER_UPDATE")
		Mock.ns.Settings.RefreshAll()
		truthy(f.heatSuspended:IsShown())
		eq(f.heatSuspended:GetText(), "The group changed during the fight: the marks come back when it ends.")
		Mock.combat.Leave()
		Mock.ns.Settings.RefreshAll()
		falsy(f.heatSuspended:IsShown())
	end)

	it("writes Italian", function()
		boot(function(M)
			M.features = { rolesignals = false, zeroclutter = false, monitor = true, alerts = true, multitarget = true, heatmap = true, profiles = false }
			M.player.locale = "itIT"
		end)
		local f = open()
		eq(f.heatRows.label:GetText(), "Colora le righe del monitor")
		eq(f.heatRaid.label:GetText(), "Segna i riquadri del raid del gioco")
	end)

	it("is absent with the switch off", function()
		boot(function(M) M.features = { rolesignals = false, zeroclutter = false, monitor = true, alerts = true, multitarget = true, heatmap = false,
			profiles = false } end)
		local f = open()
		isNil(f.heatmapCard)
		isNil(f.heatRows)
	end)
end)

describe("the Appearance card with the accessibility switch (SPEC-07 §5.4, M8.4)", function()
	before_boot(function(M) M.features = { rolesignals = false, zeroclutter = false, accessibility = true, profiles = false, heatmap = false } end)

	it("has Colours with the three palettes and a preview, and Marks, under the theme", function()
		local f = open()
		eq(#f.cards, 9, "no new card")
		for _, id in ipairs({ "standard", "redgreen", "blueyellow" }) do notNil(f.palette.buttons[id], id) end
		for _, id in ipairs({ "both", "text", "icons" }) do notNil(f.marks.buttons[id], id) end
		eq(f.palette:Active(), "standard")
		eq(f.marks:Active(), "both")
		eq(f.palette.buttons.redgreen.label:GetText(), "Red-green friendly")
		eq(f.marks.buttons.text.label:GetText(), "Words only")
		local states = {}
		for i, badge in ipairs(f.palettePreview.badges) do states[i] = badge:GetState() end
		deepEq(states, { "safe", "ward", "warning", "danger", "unknown" })
		local function y(region) local _, _, _, _, at = region:GetPoint(1) return -at end
		truthy(y(f.theme) < y(f.palette) and y(f.palette) < y(f.marks) and y(f.marks) < y(f.effects))
		truthy(f.palette:GetWidth() <= 480, "the three palettes fit the card")
		truthy(f.marks:GetWidth() <= 480)
	end)

	it("saves the choices, which apply at once, preview included", function()
		local seen = {}
		AzerothThreatwarden.Bus.On("SETTINGS_CHANGED", function(key) seen[#seen + 1] = key end)
		local f = open()
		f.palette.buttons.redgreen:Click()
		eq(account().palette, "redgreen")
		eq(Theme().Palette(), "redgreen")
		local r, g, b = f.palettePreview.badges[1].fill:GetVertexColor()
		deepEq({ r, g, b }, { 0x0D / 255, 0x7F / 255, 0xF2 / 255 })
		f.marks.buttons.icons:Click()
		eq(account().marks, "icons")
		eq(Theme().MarksMode(), "icons")
		deepEq(seen, { "account.settings.palette", "account.settings.marks" })
		eq(#Mock.errors, 0)
	end)

	it("follows a change made elsewhere and Reset settings", function()
		local f = open()
		Config():Set("account.settings.palette", "blueyellow")
		Config():Set("account.settings.marks", "text")
		eq(f.palette:Active(), "blueyellow")
		eq(f.marks:Active(), "text")
		f.reset:Click()
		f.reset:Click()
		eq(f.palette:Active(), "standard")
		eq(f.marks:Active(), "both")
		eq(Theme().Palette(), "standard")
	end)

	describe("in Italian", function()
		before_boot(function(M) M.features = { rolesignals = false, zeroclutter = false, accessibility = true, profiles = false,
			heatmap = false } M.player.locale = "itIT" end)

		it("fits the card and says the choices", function()
			local f = open()
			eq(f.palette.buttons.redgreen.label:GetText(), "Per rosso-verde")
			eq(f.marks.buttons.icons.label:GetText(), "Solo icone")
			truthy(f.palette:GetWidth() <= 480)
			truthy(f.marks:GetWidth() <= 480)
		end)
	end)
end)

describe("the colour of what is on, in the Appearance card (ADR 0032)", function()
	it("is under the theme, with or without the accessibility switch, saved and applied at once", function()
		for _, accessibility in ipairs({ true, false }) do
			boot(function(M) M.features = { rolesignals = false, zeroclutter = false, accessibility = accessibility, profiles = false,
				heatmap = false } end)
			local f = open()
			local choice = f.activeColour.control
			eq(choice:Active(), "theme")
			eq(choice.buttons.theme.label:GetText(), "Theme colour")
			eq(choice.buttons.teal.label:GetText(), "Teal")
			local function y(region) local _, _, _, _, at = region:GetPoint(1) return -at end
			truthy(y(f.theme) < y(f.activeColour) and y(f.activeColour) < y(f.effects))
			choice.buttons.teal:Click()
			eq(account().activeColour, "teal")
			eq(Theme().ActiveColour(), "teal")
			deepEq({ choice.thumb:GetVertexColor() }, { Theme().Color("control-active") })
			Config():Set("account.settings.activeColour", "theme")
			eq(choice:Active(), "theme")
			choice.buttons.teal:Click()
			f.reset:Click()
			f.reset:Click()
			eq(choice:Active(), "theme")
			eq(Theme().ActiveColour(), "theme")
			eq(#Mock.errors, 0)
		end
	end)
end)

describe("the Appearance card with the accessibility switch off", function()
	before_boot(function(M) M.features = { rolesignals = false, zeroclutter = false, accessibility = false, profiles = false, heatmap = false } end)

	it("has no Colours nor Marks", function()
		local f = open()
		isNil(f.palette)
		isNil(f.marks)
		isNil(f.palettePreview)
	end)
end)

-- The *Combat view* card (SPEC-03 §7.7, M9.4): only with the `zeroclutter` switch on; every control changes what the
-- window shows, at once out of combat and at the next fight what a choice takes away.
describe("the Combat view card (SPEC-03 §7.7)", function()
	local ON = { monitor = true, multitarget = true, alerts = true, coach = true, profiles = false, heatmap = false,
		zeroclutter = true, rolesignals = false }
	before_boot(function(M) M.features = ON end)

	local function settings() return account() end
	local function Z() return AzerothThreatwarden.Clutter end
	local function slide(box, value)
		Mock.RunScript(box.slider, "OnMouseDown", "LeftButton")
		box.slider:SetValue(value)
		Mock.RunScript(box.slider, "OnMouseUp", "LeftButton")
	end
	local function ensureMate()
		if not Mock.units.Get("tank") then Mock.units.Add("tank", { class = "WARRIOR", role = "TANK" }) end
	end
	local function join(raid)
		ensureMate()
		Mock.group.Set{ raid = raid == true, members = { "tank" } }
	end
	local function role(r)
		Mock.player.role = r
		Mock.Fire("PLAYER_ROLES_ASSIGNED")
	end

	it("comes after Window, and takes When the window shows away from the Monitor card", function()
		local f = open()
		eq(#f.cards, 10)
		eq(f.cards[5], f.combatCard)
		eq(f.cards[6], f.monitorCard)
		truthy(f.combatCard:IsShown())
		isNil(f.show)
		eq(#Mock.errors, 0)
	end)

	it("shows the saved values with the defaults of SPEC-03 §7.6", function()
		local f = open()
		eq(f.viewShow:Selected(), "auto")
		eq(f.viewShowNote:GetText(), "Opens when a fight starts or you join a group, and closes after a fight outside a group.")
		eq(f.hideDelay.value:GetText(), "10 s")
		truthy(f.viewMinimal.control:IsOn())
		eq(f.viewFocus:Active(), "auto")
		eq(f.viewStrip:Active(), "auto")
		falsy(f.viewWait:IsShown())
		isNil(f.viewProfile, "no profile note without the profiles")
	end)

	it("writes every choice, and the window obeys at once", function()
		local seen = {}
		AzerothThreatwarden.Bus.On("SETTINGS_CHANGED", function(key) seen[#seen + 1] = key end)
		local f = open()
		f.viewShow:Select("combat")
		eq(settings().monitor.show, "combat")
		eq(AzerothThreatwarden.Window.ShowMode(), "combat")
		eq(f.viewShowNote:GetText(),
			"Opens when a fight starts and closes after it, in a group too. A window you opened yourself stays.")
		slide(f.hideDelay, 30)
		eq(settings().monitor.hideDelay, 30)
		eq(AzerothThreatwarden.Window.HideDelay(), 30)
		f.viewMinimal.control:Click()
		eq(settings().view.minimal, false)
		f.viewFocus.buttons.always:Click()
		eq(settings().view.focus, "always")
		f.viewStrip.buttons.always:Click()
		eq(settings().view.strip, "always")
		deepEq(seen, { "account.settings.monitor.show", "account.settings.monitor.hideDelay",
			"account.settings.view.minimal", "account.settings.view.focus", "account.settings.view.strip" })
		eq(#Mock.errors, 0)
	end)

	it("dims the delay while the window never closes by itself", function()
		local f = open()
		for _, mode in ipairs({ "always", "manual" }) do
			f.viewShow:Select(mode)
			falsy(f.hideDelay.slider:IsEnabled(), mode)
			eq(f.hideDelay:GetAlpha(), 0.45)
		end
		for _, mode in ipairs({ "combat", "auto" }) do
			f.viewShow:Select(mode)
			truthy(f.hideDelay.slider:IsEnabled(), mode)
			eq(f.hideDelay:GetAlpha(), 1)
		end
	end)

	it("dims the pull bar and the Coach strip where they do not exist, with the reason in a tooltip", function()
		local f = open()
		local Config_, Tip = Config(), AzerothThreatwarden.Widgets.Tooltip
		local function tipOf(region)
			Mock.RunScript(region, "OnEnter")
			local text = table.concat(Tip.Lines(), "\n")
			local shown = Tip.IsShown()
			Mock.RunScript(region, "OnLeave")
			return shown and text or nil
		end
		isNil(tipOf(f.viewFocus.row))
		isNil(tipOf(f.viewStrip.buttons.auto))
		Config_:Set("account.settings.mobs.enabled", false)
		eq(f.viewFocus.enabled, false)
		eq(tipOf(f.viewFocus.row), "Other mobs are off in Settings.")
		eq(tipOf(f.viewFocus.buttons.always), "Other mobs are off in Settings.")
		matches(f.viewNow:GetText(), "no pull bar %(other mobs are off%)")
		Config_:Set("account.settings.coach.enabled", false)
		truthy(f.viewStrip.enabled, "the alert message still wants the strip")
		Config_:Set("account.settings.alerts.window", false)
		eq(f.viewStrip.enabled, false)
		eq(tipOf(f.viewStrip.row), "The Coach and the alert message are off in Settings.")
		matches(f.viewNow:GetText(), "no Coach strip")
		Config_:Set("account.settings.mobs.enabled", true)
		truthy(f.viewFocus.enabled)
	end)

	it("says what the Smart rules do in the group and with the role of now", function()
		-- the role is read at the events of the profiles (shipped on)
		boot(function(M)
			M.features = { rolesignals = false, monitor = true, multitarget = true, alerts = true, coach = true, heatmap = false,
				profiles = true, zeroclutter = true }
		end)
		local f = open()
		eq(f.viewNow:GetText(), "Smart, now: you are alone: no pull bar, the Coach strip opens with its first message.")
		join(false)
		eq(f.viewNow:GetText(), "Smart, now: you are in a party: the pull bar stays, the Coach strip stays.")
		join(true)
		role("HEALER")
		eq(f.viewNow:GetText(), "Smart, now: you are in a raid (group role: Healer, detected): the pull bar comes back "
			.. "for a danger to you, the Coach strip stays.")
		role("NONE")
		eq(f.viewNow:GetText(), "Smart, now: you are in a raid (no group role): the pull bar stays, the Coach strip stays.")
		UnitGroupRolesAssigned = function() return Mock.Secret("string") end
		Mock.Fire("PLAYER_ROLES_ASSIGNED")
		matches(f.viewNow:GetText(), "^Smart, now: you are in a raid %(")
	end)

	it("says the raid role is not read before a fight without the profiles", function()
		join(true)
		role("HEALER")
		local f = open()
		eq(f.viewNow:GetText(),
			"Smart, now: you are in a raid (group role not read): the pull bar stays, the Coach strip stays.")
	end)

	it("says that a choice taking a part away waits for the next fight", function()
		join(false)
		local f = open()
		falsy(f.viewWait:IsShown())
		Mock.combat.Enter()
		truthy(f.viewWait:IsShown())
		eq(f.viewWait:GetText(), "Applies at the next fight: during this one a part can only come back.")
		Mock.combat.Leave()
		falsy(f.viewWait:IsShown())
		eq(#Mock.errors, 0)
	end)

	it("changes what the minimal view shows: at once back in a fight, at the next fight taken away", function()
		join(false)
		local f = open()
		Mock.combat.Enter()
		eq(Z().State("tabs"), "hidden")
		f.viewMinimal.control:Click()
		eq(Z().State("tabs"), "shown", "off: back at once")
		f.viewMinimal.control:Click()
		eq(Z().State("tabs"), "shown", "on again: it waits for the next fight")
		Mock.combat.Leave()
		Mock.combat.Enter()
		eq(Z().State("tabs"), "hidden")
		truthy(not W():Frame().tabs.compact:IsShown())
		eq(#Mock.errors, 0)
	end)

	it("changes the pull bar and the strip: at once out of combat, at the next fight in combat", function()
		local f = open()
		eq(Z().State("focus"), "hidden", "alone: out by the Smart rules")
		eq(Z().State("strip"), "waiting")
		f.viewFocus.buttons.always:Click()
		f.viewStrip.buttons.always:Click()
		eq(Z().State("focus"), "shown")
		eq(Z().State("strip"), "shown")
		Mock.combat.Enter()
		f.viewFocus.buttons.auto:Click()
		f.viewStrip.buttons.auto:Click()
		eq(Z().State("focus"), "shown", "waits")
		eq(Z().State("strip"), "shown", "waits")
		Mock.combat.Leave()
		Mock.combat.Enter()
		eq(Z().State("focus"), "hidden")
		eq(Z().State("strip"), "waiting")
	end)

	it("says Not saved on read-only data", function()
		boot(function(M)
			M.features = ON
			M.saved = { AzerothThreatwardenDB = { schema = 999 } }
		end)
		local f = open()
		f.viewMinimal.control:Click()
		matches(f.combatCard.status:GetText(), "^Not saved")
		eq(#Mock.errors, 0)
	end)

	it("is not there with the switch off, and the Monitor card keeps When the window shows", function()
		boot(function(M) M.features = { rolesignals = false, monitor = true, zeroclutter = false, profiles = false, heatmap = false } end)
		local f = open()
		isNil(f.combatCard)
		notNil(f.show)
		isNil(f.show.buttons.combat)
	end)
end)

describe("the Signals card (SPEC-04 §8.8, M12.4)", function()
	local function ON(over)
		local on = { zeroclutter = false, monitor = true, alerts = true, coach = true, recording = false, multitarget = true,
			timetopull = true, profiles = false, heatmap = false, rolesignals = true }
		for k, v in pairs(over or {}) do on[k] = v end
		return on
	end
	before_boot(function(M) M.features = ON() end)
	local function signals() return AzerothThreatwardenDB.settings.signals end

	it("stands after Alerts and before Reset, with the three switches on", function()
		local f = open()
		truthy(f.cards[#f.cards - 1] == f.signalsCard, "before Reset")
		truthy(f.cards[#f.cards - 2] == f.alertsCard, "after Alerts")
		truthy(f.signalsCard:IsShown())
		truthy(f.sigOtherMob.control:IsOn())
		truthy(f.sigSpread.control:IsOn())
		truthy(f.sigDrop.control:IsOn())
		eq(f.sigOtherMob.label:GetText(), "Another mob may change hands (tank)")
		eq(f.sigSpread.label:GetText(), "High threat on several mobs (healer)")
		eq(f.sigDrop.label:GetText(), "Threat drops (all roles)")
		eq(#Mock.errors, 0)
	end)

	it("saves every switch at once, and each changes what the Coach shows", function()
		local seen = {}
		AzerothThreatwarden.Bus.On("SETTINGS_CHANGED", function(key) seen[#seen + 1] = key end)
		local f = open()
		f.sigOtherMob.control:Click()
		f.sigSpread.control:Click()
		f.sigDrop.control:Click()
		deepEq(signals(), { otherMob = false, spread = false, drop = false })
		deepEq(seen, { "account.settings.signals.otherMob", "account.settings.signals.spread",
			"account.settings.signals.drop" })
		f.sigDrop.control:Click()
		eq(signals().drop, true)
		eq(#Mock.errors, 0)
	end)

	it("has no needs line with the Dungeon Focus and Time-to-Pull on, and says which one is missing", function()
		local f = open()
		falsy(f.sigNeedsPull:IsShown())
		falsy(f.sigNeedsFocus:IsShown())
		boot(function(M) M.features = ON{ timetopull = false } end)
		f = open()
		truthy(f.sigNeedsPull:IsShown())
		eq(f.sigNeedsPull:GetText(), "Needs Time-to-Pull")
		falsy(f.sigNeedsFocus:IsShown())
		boot(function(M) M.features = ON{ multitarget = false, timetopull = false } end)
		f = open()
		eq(f.sigNeedsPull:GetText(), "Needs the Dungeon Focus")
		eq(f.sigNeedsFocus:GetText(), "Needs the Dungeon Focus")
		truthy(f.sigNeedsFocus:IsShown())
	end)

	it("keeps the switches on screen but inactive while the Coach is off", function()
		local f = open()
		f.coach.control:Click()
		for _, row in ipairs({ f.sigOtherMob, f.sigSpread, f.sigDrop }) do
			truthy(row:IsShown())
			falsy(row.control:IsEnabled())
		end
		f.coach.control:Click()
		truthy(f.sigDrop.control:IsEnabled())
	end)

	it("is not there with the `rolesignals` switch off or the Coach off, and the keys stay", function()
		local count = #open().cards
		boot(function(M) M.features = ON{ rolesignals = false } end)
		local f = open()
		isNil(f.signalsCard)
		eq(#f.cards, count - 1)
		eq(AzerothThreatwardenDB.settings.signals.drop, true, "the keys exist anyway")
		boot(function(M) M.features = ON{ coach = false } end)
		isNil(open().signalsCard)
	end)

	it("follows Reset settings back to the defaults", function()
		local f = open()
		f.sigDrop.control:Click()
		f.sigSpread.control:Click()
		f.reset:Click()
		f.reset:Click()
		truthy(f.sigDrop.control:IsOn())
		truthy(f.sigSpread.control:IsOn())
	end)

	it("says it in Italian", function()
		boot(function(M) M.player.locale = "itIT" end)
		local f = open()
		eq(f.sigDrop.label:GetText(), "Cali di threat (tutti i ruoli)")
		eq(f.sigOtherMob.label:GetText(), "Un altro mob può cambiare di mano (tank)")
		eq(#Mock.errors, 0)
	end)

	it("says Not saved on read-only data", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 99 } }
		end)
		local f = open()
		f.sigDrop.control:Click()
		truthy(f.signalsCard.status:IsShown())
		contains(f.signalsCard.status:GetText(), "Not saved")
	end)
end)

describe("the Signals card changes what the Coach shows (M12.4)", function()
	before_boot(function(M) M.features = { rolesignals = false, zeroclutter = false, monitor = true, alerts = true, coach = true,
		multitarget = false, profiles = false, heatmap = false, rolesignals = true } end)

	local function demoRules()
		local seen = {}
		Mock.ns.Demo.Start()
		for _ = 1, 30 * 5 do
			Mock.Advance(0.2)
			local tip = Mock.ns.Coach.Current()
			if tip then seen[tip.rule] = true end
		end
		Mock.ns.Demo.Stop()
		return seen
	end

	it("the threat drops switch gives D7 in the demo, and without it none", function()
		local f = open()
		truthy(demoRules().D7)
		f.sigDrop.control:Click()
		falsy(demoRules().D7)
		f.sigDrop.control:Click()
		truthy(demoRules().D7)
		eq(#Mock.errors, 0)
	end)
end)

describe("the Plateswarden card with the `plates` switch off (SPEC-10 §10)", function()
	it("is not there", function()
		local f = open()
		isNil(f.platesCard)
		eq(#f.cards, 9)
	end)
end)

describe("the Plateswarden card (SPEC-10 §10, M14.7)", function()
	local MODULE = "AzerothThreatwarden_Plateswarden"
	local P = "account.settings.plates."
	local function stored(key) return Config():Get(P .. key) end
	local function plate() return Mock.plates.Show("nameplate1", "orc") end
	local function ours(frame) return Mock.ns.PlateFrames.FrameOf(frame) end
	local function boot(extra)
		T.boot(function(M)
			M.features = { plates = true, zeroclutter = false, profiles = false, heatmap = false, rolesignals = false }
			M.units.Add("orc", { name = "Orc Grunt", hostile = true, level = 12 })
			if extra then extra(M) end
		end)
	end

	it("has the switch at the top, the cast bar, the scale, the level, the key's note and the limits", function()
		boot()
		local f = open()
		notNil(f.platesCard)
		eq(#f.cards, 10)
		truthy(f.platesEnabled.control:IsOn())
		truthy(f.platesCast.control:IsOn())
		eq(f.platesScale.value:GetText(), "100%")
		truthy(f.platesLevel.control:IsOn())
		truthy(f.platesCard.items[2].region == f.platesEnabled, "the switch is the first thing under the title")
		falsy(f.platesStopped:IsShown())
		eq(f.platesKey:GetText(), "Turn the enemy nameplates on with the game's key.")
		eq(#Mock.errors, 0)
	end)

	it("changes the plates at once and keeps the settings through /reload", function()
		boot()
		local frame = plate()
		local f = open()
		local slider = f.platesScale.slider
		Mock.RunScript(slider, "OnMouseDown", "LeftButton")
		slider:SetValue(125)
		Mock.RunScript(slider, "OnValueChanged", 125, true)
		eq(f.platesScale.value:GetText(), "125%")
		eq(stored("scale"), 1, "saved when the thumb is released")
		Mock.RunScript(slider, "OnMouseUp", "LeftButton")
		eq(stored("scale"), 1.25)
		eq(ours(frame):GetScale(), 1.25)
		truthy(ours(frame).parts.level:IsShown())
		f.platesLevel.control:Click()
		falsy(ours(frame).parts.level:IsShown())
		f.platesCast.control:Click()
		eq(stored("cast"), false)
		falsy(Mock.ns.Plates.castsWanted)
		f.platesEnabled.control:Click()
		falsy(Mock.ns.PlateFrames.Active())
		falsy(ours(frame):IsShown())
		Mock.Reload()
		eq(#Mock.errors, 0)
		f = open()
		falsy(f.platesEnabled.control:IsOn())
		falsy(f.platesCast.control:IsOn())
		falsy(f.platesLevel.control:IsOn())
		eq(f.platesScale.value:GetText(), "125%")
		falsy(Mock.ns.PlateFrames.Active())
		f.platesEnabled.control:Click()
		truthy(Mock.ns.PlateFrames.Active())
	end)

	it("goes back to the defaults with Reset settings, the plates too", function()
		boot()
		local frame = plate()
		local f = open()
		local slider = f.platesScale.slider
		slider:SetValue(50)
		Mock.RunScript(slider, "OnValueChanged", 50, true)
		eq(stored("scale"), 0.5)
		eq(ours(frame):GetScale(), 0.5)
		f.reset:Click()
		f.reset:Click()
		eq(stored("scale"), 1)
		eq(ours(frame):GetScale(), 1)
		eq(f.platesScale.value:GetText(), "100%")
	end)

	it("offers the colour by risk and the compact badge only with `platethreat` (M15.4)", function()
		boot()
		local f = open()
		isNil(f.platesRiskColour)
		isNil(f.platesCompact)
		boot(function(M) M.features.platethreat = true end)
		f = open()
		falsy(f.platesRiskColour.control:IsOn())
		falsy(f.platesCompact.control:IsOn())
		f.platesRiskColour.control:Click()
		f.platesCompact.control:Click()
		eq(stored("riskColour"), true)
		eq(stored("compact"), true)
		Mock.Reload()
		f = open()
		truthy(f.platesRiskColour.control:IsOn())
		truthy(f.platesCompact.control:IsOn())
		f.reset:Click()
		f.reset:Click()
		eq(stored("riskColour"), false)
		eq(stored("compact"), false)
		falsy(f.platesRiskColour.control:IsOn())
		eq(#Mock.errors, 0)
	end)

	it("offers the advice above the name only with `platethreat`, inactive while the Coach is off (M15.5)", function()
		boot()
		isNil(open().platesAdvice)
		boot(function(M)
			M.features.platethreat = true
			M.features.coach = true
		end)
		local f = open()
		truthy(f.platesAdvice.control:IsOn())
		truthy(f.platesAdvice.control:IsEnabled())
		falsy(f.platesNeedsCoach:IsShown())
		f.platesAdvice.control:Click()
		eq(stored("advice"), false)
		truthy(Config():Set("account.settings.coach.enabled", false))
		falsy(f.platesAdvice.control:IsEnabled())
		truthy(f.platesNeedsCoach:IsShown())
		eq(f.platesNeedsCoach:GetText(), "Needs the Coach.")
		truthy(Config():Set("account.settings.coach.enabled", true))
		truthy(f.platesAdvice.control:IsEnabled())
		f.reset:Click()
		f.reset:Click()
		eq(stored("advice"), true)
		truthy(f.platesAdvice.control:IsOn())
		boot(function(M)
			M.features.platethreat = true
			M.features.coach = false
		end)
		f = open()
		falsy(f.platesAdvice.control:IsEnabled())
		truthy(f.platesNeedsCoach:IsShown())
		eq(#Mock.errors, 0)
	end)

	local function withIcons(M)
		M.features.platethreat = true
		M.features.callicons = true
	end

	local function withMark(M)
		M.features.vigilwarden = true
		M.features.rangebands = true
		M.features.proximity = true
	end

	it("offers the mark of the nearest aggro risk only with the proximity switches and Vigilwarden loaded (M21.6)",
		function()
			boot()
			isNil(open().platesVigilMark)
			for _, switch in ipairs({ "vigilwarden", "rangebands", "proximity" }) do
				boot(function(M)
					withMark(M)
					M.features[switch] = false
				end)
				isNil(open().platesVigilMark, switch)
			end
			boot(function(M)
				withMark(M)
				M.addons = { AzerothThreatwarden_Vigilwarden = false }
			end)
			isNil(open().platesVigilMark, "Vigilwarden is not loaded")
			boot(withMark)
			local f = open()
			notNil(f.platesVigilMark)
			falsy(f.platesVigilMark.control:IsOn())
			falsy(f.platesVigilMark.control:IsEnabled(), "Vigilwarden's proximity is off")
			falsy(f.platesVigilOff:IsShown(), "the card says why only for Vigilwarden off")
			truthy(Config():Set("account.settings.vigil.proximity.enabled", true))
			truthy(f.platesVigilMark.control:IsEnabled())
			f.platesVigilMark.control:Click()
			eq(stored("vigilMark"), true)
			truthy(f.platesVigilMark.control:IsOn())
			truthy(Config():Set("account.settings.vigil.enabled", false))
			falsy(f.platesVigilMark.control:IsEnabled())
			truthy(f.platesVigilOff:IsShown())
			eq(f.platesVigilOff:GetText(), "Vigilwarden is off. Turn it on in the Vigilwarden card.")
			truthy(Config():Set("account.settings.vigil.enabled", true))
			f.reset:Click()
			f.reset:Click()
			eq(stored("vigilMark"), false)
			falsy(f.platesVigilMark.control:IsOn())
			eq(#Mock.errors, 0)
		end)

	it("offers the call icons and the glossary only with `callicons` (M18.6)", function()
		boot(function(M) M.features.platethreat = true end)
		local f = open()
		isNil(f.platesCallIcons)
		isNil(f.platesCallIconsWindow)
		isNil(f.platesGlossary)
		eq(Mock.ns.Bus.ListenerCount("CALL_ICONS_WHY_CHANGED"), 0)
		boot(function(M)
			M.features.platethreat = false
			M.features.callicons = true
		end)
		isNil(open().platesCallIcons)
		boot(withIcons)
		f = open()
		truthy(f.platesCallIcons.control:IsOn())
		truthy(f.platesCallIconsWindow.control:IsOn())
		falsy(f.platesCallWhy:IsShown())
		eq(#Mock.errors, 0)
	end)

	it("shows every icon of the glossary, in its order, with its name and colour", function()
		boot(withIcons)
		local entries = open().platesGlossary.entries
		local order = Mock.ns.CallIcons.ORDER
		eq(#entries, #order)
		for i, id in ipairs(order) do
			eq(entries[i].id, id)
			eq(entries[i].name:GetText(), Mock.ns.L["CALL_ICON_" .. id:upper()], id)
			truthy(entries[i].icon:IsShown(), id)
		end
	end)

	it("switches the call icons at once and keeps the choice through /reload and Reset settings", function()
		boot(withIcons)
		local f = open()
		f.platesCallIcons.control:Click()
		eq(stored("callIcons"), false)
		truthy(Mock.ns.CallIcons.showing, "the window still wants them")
		f.platesCallIconsWindow.control:Click()
		eq(stored("callIconsWindow"), false)
		falsy(Mock.ns.CallIcons.showing)
		Mock.Reload()
		f = open()
		falsy(f.platesCallIcons.control:IsOn())
		falsy(f.platesCallIconsWindow.control:IsOn())
		falsy(Mock.ns.CallIcons.showing)
		f.reset:Click()
		f.reset:Click()
		eq(stored("callIcons"), true)
		eq(stored("callIconsWindow"), true)
		truthy(f.platesCallIcons.control:IsOn())
		truthy(Mock.ns.CallIcons.showing)
		eq(#Mock.errors, 0)
	end)

	it("says why there is no call icon, in the fight and after it, until the next one", function()
		boot(withIcons)
		local f = open()
		local why
		local CI = Mock.ns.CallIcons
		CI.Why = function() return why end
		why = "no-tank"
		Mock.ns.Bus.Emit("CALL_ICONS_WHY_CHANGED")
		truthy(f.platesCallWhy:IsShown())
		eq(f.platesCallWhy:GetText(), "No known tank: call icons need a tank.")
		why = "no-identity"
		Mock.ns.Bus.Emit("CALL_ICONS_WHY_CHANGED")
		eq(f.platesCallWhy:GetText(), "Mob identity hidden by the game.")
		f.platesCallIcons.control:Click()
		truthy(f.platesCallWhy:IsShown(), "the window still wants the icons")
		f.platesCallIconsWindow.control:Click()
		falsy(f.platesCallWhy:IsShown(), "nothing wants them: no reason to give")
		why = false
		f.platesCallIcons.control:Click()
		falsy(f.platesCallWhy:IsShown())
		eq(#Mock.errors, 0)
	end)

	it("says the enemy nameplates are off when the game says so", function()
		boot(function(M) M.world.plates.enemyShown = false end)
		local f = open()
		eq(f.platesKey:GetText(), "Enemy nameplates are off: turn them on with the game's key.")
	end)

	it("says which addon stops the plates", function()
		boot(function(M) M.plates.LoadAddon("Plater") end)
		local f = open()
		truthy(f.platesStopped:IsShown())
		eq(f.platesStopped:GetText(), "Plateswarden is off: Plater draws the nameplates.")
	end)

	it("without the module says only how to enable it, and keeps what was saved", function()
		boot(function(M) M.addons = { [MODULE] = false } end)
		Config():Set(P .. "scale", 1.5)
		local f = open()
		notNil(f.platesCard)
		isNil(f.platesEnabled)
		isNil(f.platesScale)
		eq(f.platesMissing:GetText(), 'Plateswarden is not enabled. Tick "Azeroth Threatwarden: Plateswarden" in the '
			.. "game's AddOns list, then type /reload.")
		eq(stored("scale"), 1.5)
		eq(#Mock.errors, 0)
	end)

	it("is in Italian", function()
		boot(function(M) M.player.locale = "itIT" end)
		local f = open()
		eq(f.platesKey:GetText(), "Accendi le targhe dei nemici con il tasto del gioco.")
	end)
end)

describe("the Vigilwarden card (SPEC-11 §3.3, M20.3)", function()
	local MODULE = "AzerothThreatwarden_Vigilwarden"
	local PATH = "account.settings.vigil.enabled"
	local function boot(extra)
		T.boot(function(M)
			M.features = { vigilwarden = true, zeroclutter = false, profiles = false, heatmap = false, rolesignals = false }
			if extra then extra(M) end
		end)
	end
	local function texts(card)
		local out = {}
		for _, item in ipairs(card.items) do
			if item.region.GetText then out[#out + 1] = item.region:GetText() end
		end
		return table.concat(out, "\n")
	end

	it("is not there with the `vigilwarden` switch off", function()
		local f = open()
		isNil(f.vigilCard)
		eq(#f.cards, 9)
	end)

	it("has the switch at the top and says that no part is available yet", function()
		boot()
		local f = open()
		notNil(f.vigilCard)
		eq(#f.cards, 10)
		eq(f.vigilCard.items[1].region:GetText(), "Vigilwarden")
		truthy(f.vigilCard.items[2].region == f.vigilEnabled, "the switch is the first thing under the title")
		eq(f.vigilEnabled.label:GetText(), "Use Vigilwarden")
		truthy(f.vigilEnabled.control:IsOn())
		eq(f.vigilNone:GetText(), "No part of Vigilwarden is available in this version yet.")
		isNil(f.vigilMissing)
		eq(#Mock.errors, 0)
	end)

	it("stands after the Plateswarden card", function()
		boot(function(M) M.features.plates = true end)
		local f = open()
		for i, card in ipairs(f.cards) do
			if card == f.platesCard then truthy(f.cards[i + 1] == f.vigilCard) return end
		end
		error("no Plateswarden card")
	end)

	it("turns the module on and off at once, keeps it through /reload, and Reset settings turns it on again", function()
		boot()
		local f = open()
		f.vigilEnabled.control:Click()
		eq(Config():Get(PATH), false)
		falsy(Mock.ns.Vigil.On())
		falsy(Mock.ns.Vigil.view.Active())
		Mock.Reload()
		f = open()
		falsy(f.vigilEnabled.control:IsOn())
		f.reset:Click()
		f.reset:Click()
		eq(Config():Get(PATH), true)
		truthy(f.vigilEnabled.control:IsOn())
		eq(#Mock.errors, 0)
	end)

	it("follows /atw vw while it is on screen", function()
		boot()
		local f = open()
		Mock.Slash("/atw vw off")
		falsy(f.vigilEnabled.control:IsOn())
		Mock.Slash("/atw vw on")
		truthy(f.vigilEnabled.control:IsOn())
	end)

	it("has the switch of the flash with its note, inactive with the alerts off (M20.6)", function()
		boot(function(M) M.features.alertflash = true end)
		local f = open()
		notNil(f.vigilFlash)
		eq(f.vigilFlash.label:GetText(), "Flash the game icon on critical alerts")
		falsy(f.vigilFlash.control:IsOn())
		truthy(f.vigilFlash.control:IsEnabled())
		contains(texts(f.vigilCard), "At most once every 10 s")
		f.vigilFlash.control:Click()
		eq(Config():Get("account.settings.vigil.flash.enabled"), true)
		Config():Set("account.settings.alerts.enabled", false)
		f = open()
		falsy(f.vigilFlash.control:IsEnabled())
		truthy(f.vigilFlash.control:IsOn(), "the choice stays")
		eq(#Mock.errors, 0)
	end)

	it("has the group of the enemy proximity, only with its switches, and writes each setting (M21.5)", function()
		isNil(open().vigilNear, "no row with the switches off")
		boot(function(M) M.features = { vigilwarden = true, proximity = true, rangebands = true } end)
		local P = "account.settings.vigil.proximity."
		local f = open()
		eq(f.vigilNear.label:GetText(), "Enemies near their aggro radius")
		falsy(f.vigilNear.control:IsOn(), "off by default")
		falsy(f.vigilNearSolo.control:IsEnabled())
		falsy(f.vigilNearOffset.slider:IsEnabled())
		falsy(f.vigilNearSound.control:IsEnabled())
		f.vigilNear.control:Click()
		eq(Config():Get(P .. "enabled"), true)
		f = open()
		truthy(f.vigilNearSolo.control:IsEnabled())
		f.vigilNearSolo.control:Click()
		f.vigilNearSound.control:Click()
		f.vigilNearOffset.slider:SetValue(3)
		Mock.RunScript(f.vigilNearOffset.slider, "OnMouseUp")
		eq(Config():Get(P .. "solo"), true)
		eq(Config():Get(P .. "sound"), true)
		eq(Config():Get(P .. "offset"), 3)
		contains(texts(f.vigilCard), "Enemies without a nameplate are not seen.")
		truthy(Config():ResetSettings())
		f = open()
		falsy(f.vigilNear.control:IsOn())
		eq(#Mock.errors, 0)
	end)

	it("has the click on a row, only with its switches, inactive without the proximity, and says its limit (M21.8)",
		function()
		boot(function(M) M.features = { vigilwarden = true, proximity = true, rangebands = true } end)
		isNil(open().vigilClick, "no row with the switch off")
		boot(function(M) M.features = { vigilwarden = true, clicktarget = true } end)
		isNil(open().vigilClick, "nor without the switches it needs")
		boot(function(M) M.features = { vigilwarden = true, proximity = true, rangebands = true, clicktarget = true } end)
		local f = open()
		eq(f.vigilClick.label:GetText(), "Click a row to target the enemy")
		truthy(f.vigilClick.control:IsOn(), "on by default with the panel")
		falsy(f.vigilClick.control:IsEnabled())
		contains(texts(f.vigilCard), "it may pick another one.")
		f.vigilNear.control:Click()
		f = open()
		truthy(f.vigilClick.control:IsEnabled())
		f.vigilClick.control:Click()
		eq(Config():Get("account.settings.vigil.click.enabled"), false)
		falsy(Mock.ns.Vigil.PartOn("click"))
		truthy(Config():ResetSettings())
		eq(Config():Get("account.settings.vigil.click.enabled"), true)
		eq(#Mock.errors, 0)
	end)

	it("has no line about the missing parts once one is available", function()
		boot(function(M)
			M.features.testpart = true
			M.OnFilesLoaded(function()
				Mock.ns.Vigil.PARTS[1] = { id = "flash", switch = "testpart", labelKey = "VIGIL_TITLE" }
			end)
		end)
		isNil(open().vigilNone)
	end)

	it("without the module says only how to enable it, and keeps what was saved", function()
		boot(function(M) M.addons = { [MODULE] = false } end)
		Config():Set(PATH, false)
		local f = open()
		notNil(f.vigilCard)
		isNil(f.vigilEnabled)
		isNil(f.vigilNone)
		eq(#f.vigilCard.items, 2)
		eq(f.vigilMissing:GetText(), 'Vigilwarden is not enabled. Tick "Azeroth Threatwarden: Vigilwarden" in the '
			.. "game's AddOns list, then type /reload.")
		eq(Config():Get(PATH), false)
		eq(#Mock.errors, 0)
	end)

	it("says when the module comes from another version", function()
		boot(function(M) M.OnFilesLoaded(function() Mock.ns.MODULES[MODULE] = 9 end) end)
		local f = open()
		isNil(f.vigilEnabled)
		eq(f.vigilMissing:GetText(), '"Azeroth Threatwarden: Vigilwarden" comes from another version of Azeroth '
			.. "Threatwarden. Install the folders of the same version, then type /reload.")
	end)

	it("is in Italian", function()
		boot(function(M) M.player.locale = "itIT" end)
		local f = open()
		eq(f.vigilEnabled.label:GetText(), "Usa Vigilwarden")
		contains(texts(f.vigilCard), "Nessuna parte di Vigilwarden è ancora disponibile in questa versione.")
	end)
end)

describe("the Advice card (M16.5, SPEC-04 §9.7)", function()
	local KINDS = { "drop", "lower", "taunt", "protect" }
	local function ON(over)
		local on = { classadvice = true, zeroclutter = false, monitor = true, alerts = true, coach = true, recording = false,
			multitarget = false, profiles = false, heatmap = false, rolesignals = true }
		for k, v in pairs(over or {}) do on[k] = v end
		return on
	end
	local function rogue(M)
		M.features = ON()
		M.player.class = "ROGUE"
		M.spells.Learn(25302, 1857)
	end
	before_boot(rogue)
	local function advice() return AzerothThreatwardenDB.settings.advice end
	local function tools() return Mock.ns.AbilityBook.Count() end

	it("stands after Signals and before Reset, everything on, with the note and the book's count", function()
		local f = open()
		truthy(f.cards[#f.cards - 1] == f.adviceCard, "before Reset")
		truthy(f.cards[#f.cards - 2] == f.signalsCard, "after Signals")
		truthy(f.advEnabled.control:IsOn())
		for _, kind in ipairs(KINDS) do truthy(f["adv_" .. kind].control:IsOn(), kind) end
		eq(f.advEnabled.label:GetText(), "Class-aware advice")
		eq(f.adv_drop.label:GetText(), "Drops threat (damage, healer)")
		eq(f.adv_protect.label:GetText(), "Protects another (tank)")
		eq(f.advStatus:GetText(), "Known tools: 2")
		truthy(f.advStatus:IsShown())
		eq(#Mock.errors, 0)
	end)

	it("saves every switch at once; off, the book stops and the kinds are inactive", function()
		local f = open()
		for _, kind in ipairs(KINDS) do
			f["adv_" .. kind].control:Click()
			eq(advice()[kind], false, kind)
		end
		f.advEnabled.control:Click()
		eq(advice().enabled, false)
		falsy(Mock.ns.AbilityBook.active, "at once")
		eq(tools(), 0)
		falsy(f.advStatus:IsShown())
		for _, kind in ipairs(KINDS) do falsy(f["adv_" .. kind].control:IsEnabled(), kind) end
		f.advEnabled.control:Click()
		eq(tools(), 2, "at once")
		eq(f.advStatus:GetText(), "Known tools: 2")
		truthy(f.adv_drop.control:IsEnabled())
		eq(#Mock.errors, 0)
	end)

	it("keeps every choice across a reload", function()
		local f = open()
		f.adv_lower.control:Click()
		f.advEnabled.control:Click()
		Mock.Reload()
		f = open()
		falsy(f.advEnabled.control:IsOn())
		falsy(f.adv_lower.control:IsOn())
		truthy(f.adv_drop.control:IsOn())
		falsy(Mock.ns.AbilityBook.active)
	end)

	it("follows the book when the spells change", function()
		local f = open()
		Mock.spells.Forget(1857)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(3)
		eq(f.advStatus:GetText(), "Known tools: 1")
		Mock.spells.Forget(25302)
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(3)
		eq(f.advStatus:GetText(), "No threat tool known for this character")
		Mock.spells.Answer("known", "secret")
		Mock.Fire("SPELLS_CHANGED")
		Mock.Advance(3)
		eq(f.advStatus:GetText(), "Not available")
	end)

	it("keeps the controls on screen but inactive while the Coach is off, and Reset brings the defaults back", function()
		local f = open()
		f.adv_taunt.control:Click()
		f.coach.control:Click()
		falsy(f.advEnabled.control:IsEnabled())
		falsy(f.adv_drop.control:IsEnabled())
		truthy(f.adviceCard:IsShown())
		f.coach.control:Click()
		truthy(f.advEnabled.control:IsEnabled())
		f.reset:Click()
		f.reset:Click()
		truthy(f.adv_taunt.control:IsOn())
	end)

	it("is not there with the `classadvice` switch off or the Coach off, and the keys stay", function()
		boot(function(M) M.features = ON{ classadvice = false } end)
		isNil(open().adviceCard)
		eq(advice().enabled, true)
		boot(function(M) M.features = ON{ coach = false } end)
		isNil(open().adviceCard)
	end)

	it("says it in Italian", function()
		boot(function(M) rogue(M); M.player.locale = "itIT" end)
		local f = open()
		eq(f.advEnabled.label:GetText(), "Consigli per la tua classe")
		eq(f.adv_taunt.label:GetText(), "Riprende il mob (tank)")
		eq(f.advStatus:GetText(), "Strumenti conosciuti: 2")
		eq(#Mock.errors, 0)
	end)

	it("says Not saved on read-only data", function()
		boot(function(M) rogue(M); M.saved = { AzerothThreatwardenDB = { schema = 99 } } end)
		local f = open()
		f.adv_drop.control:Click()
		truthy(f.adviceCard.status:IsShown())
		contains(f.adviceCard.status:GetText(), "Not saved")
	end)
end)

describe("the tactical group of the Advice card (M17.5, SPEC-04 §10.7)", function()
	local KEYS = { "interrupt", "control", "weaken", "strip", "toTank" }
	local function ON(over)
		local on = { classadvice = true, tactics = true, zeroclutter = false, monitor = true, alerts = true, coach = true,
			recording = false, multitarget = false, profiles = false, heatmap = false, rolesignals = true }
		for k, v in pairs(over or {}) do on[k] = v end
		return on
	end
	before_boot(function(M)
		M.features = ON()
		M.player.class = "ROGUE"
		M.spells.Learn(25302, 1857)
	end)
	local function tactics() return AzerothThreatwardenDB.settings.tactics end

	it("stands in the Advice card with everything on, the roles and the notes", function()
		local f = open()
		truthy(f.tacEnabled.control:IsOn())
		for _, key in ipairs(KEYS) do truthy(f["tac_" .. key].control:IsOn(), key) end
		eq(f.tacEnabled.label:GetText(), "Tactical advice")
		eq(f.tac_interrupt.label:GetText(), "Interrupt a casting mob (everyone)")
		eq(f.tac_control.label:GetText(), "Control a mob on another (damage, healer)")
		eq(f.tac_toTank.label:GetText(), "Suggest moving towards the tank (damage, healer)")
		truthy(f.tacNeedsAuras:IsShown(), "P16 has not said enemy buffs can be read")
		eq(#Mock.errors, 0)
	end)

	it("saves every switch at once and keeps it across a reload; off, the rules are inactive", function()
		local f = open()
		for _, key in ipairs(KEYS) do
			f["tac_" .. key].control:Click()
			eq(tactics()[key], false, key)
		end
		f.tacEnabled.control:Click()
		eq(tactics().enabled, false)
		for _, key in ipairs(KEYS) do falsy(f["tac_" .. key].control:IsEnabled(), key) end
		Mock.Reload()
		f = open()
		falsy(f.tacEnabled.control:IsOn())
		falsy(f.tac_weaken.control:IsOn())
		f.tacEnabled.control:Click()
		truthy(f.tac_weaken.control:IsEnabled() == true)
	end)

	it("is inactive with the advice off and absent with the tactics switch off, the keys staying", function()
		local f = open()
		f.advEnabled.control:Click()
		falsy(f.tacEnabled.control:IsEnabled())
		boot(function(M) M.features = ON{ tactics = false } end)
		isNil(open().tacEnabled)
		eq(tactics().interrupt, true)
	end)

	it("says it in Italian", function()
		boot(function(M)
			M.features = ON(); M.player.class = "ROGUE"; M.spells.Learn(25302, 1857); M.player.locale = "itIT"
		end)
		local f = open()
		eq(f.tacEnabled.label:GetText(), "Consigli tattici")
		eq(f.tac_interrupt.label:GetText(), "Interrompi un mob che lancia (tutti)")
		eq(#Mock.errors, 0)
	end)
end)
