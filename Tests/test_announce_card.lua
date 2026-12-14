-- The *Crowd control announcement* card (M24.4, SPEC-12 §1.8; ADR 0033): the one setting of the addon that writes where
-- others read. The card shows the message as Data/ControlNotice.lua writes it, when nothing is sent and why it cannot
-- work; it writes nothing itself (the harness fails any test that leaves a call to the chat behind).

local ON, CHANNEL = "account.settings.announce.enabled", "account.settings.announce.channel"

local function ATW() return AzerothThreatwarden end
local function L(key) return ATW().L[key] end
local function set(path, value) truthy(ATW().Config:Set(path, value), path) end
local function saved() return AzerothThreatwardenDB.settings.announce end

local function open()
	ATW().Window:OpenPage("settings")
	local view = ATW().SettingsWindow.View()
	view:Refresh()
	return view.settings, view
end

local FEATURES = { monitor = true, alerts = true, coach = true, recording = false, rolesignals = true, profiles = false,
	heatmap = false, zeroclutter = false, ccannounce = true }

describe("the announcement's card (SPEC-12 §1.8)", function()
	before_boot(function(M) M.features = FEATURES end)

	it("stands after Signals, off, with the channel inactive", function()
		local f = open()
		local at = {}
		for i, card in ipairs(f.cards) do at[card] = i end
		eq(at[f.announceCard], at[f.signalsCard] + 1)
		truthy(f.announceCard:IsShown())
		falsy(f.announceEnabled.control:IsOn())
		truthy(f.announceEnabled.control:IsEnabled())
		falsy(ATW().Settings.IsOff(f.announceEnabled.control))
		truthy(ATW().Settings.IsOff(f.announceChannel.control))
		eq(f.announceChannel.control:Active(), "group")
		falsy(f.announceWarn:IsShown())
		eq(#Mock.errors, 0)
	end)

	it("shows the message as ControlNotice writes it, the full form as something the game hides", function()
		local f = open()
		local CN = ATW().ControlNotice
		eq(f.announcePlain:GetText(), L("SET_ANNOUNCE_PLAIN"):format(CN.Compose()))
		contains(f.announcePlain:GetText(), "I am crowd controlled")
		eq(f.announceFull:GetText(), L("SET_ANNOUNCE_FULL"):format(CN.Compose("STUN", 62, 4)))
		contains(f.announceFull:GetText(), "stunned, health 62%, 4 s left")
		local texts = {}
		for _, item in ipairs(f.announceCard.items) do
			if item.region.GetText then texts[item.region:GetText()] = true end
		end
		for _, key in ipairs({ "SET_ANNOUNCE_NOTE", "SET_ANNOUNCE_SAY_NOTE", "SET_ANNOUNCE_HIDDEN", "SET_ANNOUNCE_SILENT" }) do
			truthy(texts[L(key)], key)
		end
	end)

	it("saves the switch and the channel, and writes nothing in the chat", function()
		local seen = {}
		ATW().Bus.On("SETTINGS_CHANGED", function(key) seen[#seen + 1] = key end)
		local f = open()
		f.announceEnabled.control:Click()
		eq(saved().enabled, true)
		truthy(ATW().ControlNotice.Listening())
		falsy(ATW().Settings.IsOff(f.announceChannel.control))
		f.announceChannel.control:Select("say")
		eq(saved().channel, "say")
		deepEq(seen, { ON, CHANNEL })
		f.announceEnabled.control:Click()
		eq(saved().enabled, false)
		falsy(ATW().ControlNotice.Listening())
		eq(#Mock.errors, 0)
	end)

	it("says that the game blocked the message, read when the page is drawn", function()
		local f, view = open()
		ATW().ControlNotice.Reason = function() return "blocked" end
		falsy(f.announceWarn:IsShown(), "no event says it changed")
		view:Refresh()
		truthy(f.announceWarn:IsShown())
		eq(f.announceWarn.text:GetText(), L("SET_ANNOUNCE_BLOCKED"))
		truthy(f.announceEnabled.control:IsEnabled(), "the setting stays the player's")
	end)

	it("says that the client does not offer it, with its controls inactive", function()
		set(ON, true)
		ATW().Compat.api["chat.Send"] = { state = "missing" }
		local f = open()
		truthy(f.announceWarn:IsShown())
		eq(f.announceWarn.text:GetText(), L("WHY_OFF_CLIENT"))
		truthy(ATW().Settings.IsOff(f.announceEnabled.control))
		truthy(ATW().Settings.IsOff(f.announceChannel.control))
	end)

	it("goes back to off and the group with Reset settings", function()
		set(ON, true)
		set(CHANNEL, "say")
		local f = open()
		f.reset:Click()
		f.reset:Click()
		falsy(f.announceEnabled.control:IsOn())
		eq(f.announceChannel.control:Active(), "group")
	end)
end)

describe("the announcement's card with the switch off", function()
	before_boot(function(M)
		local features = {}
		for k, v in pairs(FEATURES) do features[k] = v end
		features.ccannounce = false
		M.features = features
	end)

	it("does not exist", function()
		local f = open()
		isNil(f.announceCard)
		isNil(f.announceEnabled)
		for _, e in ipairs(ATW().Settings.controls) do falsy(e.id:find("^announce"), e.id) end
		eq(#Mock.errors, 0)
	end)
end)

describe("the announcement's card in Italian, narrow", function()
	before_boot(function(M)
		M.features = FEATURES
		M.player.locale = "itIT"
	end)

	it("shows the sentences in Italian and lets every line fit", function()
		local f, view = open()
		Mock.RunScript(view, "OnSizeChanged", 300, 400)
		contains(f.announcePlain:GetText(), "Sono sotto CC")
		contains(f.announceFull:GetText(), "stordito, vita 62%, ancora 4 s")
		for _, row in ipairs({ f.announceEnabled, f.announceChannel }) do
			local used = row.label:GetStringHeight() + (row.stacked and row.control:GetHeight() or 0)
			truthy(row:GetHeight() >= used - 0.5, row.label:GetText() .. ": " .. row:GetHeight() .. " < " .. used)
		end
		eq(#Mock.errors, 0)
	end)
end)
