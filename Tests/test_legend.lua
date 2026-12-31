-- The in-game legend (M18.15, SPEC-03 §4.12; ui-style 3.18): the page *Legend* of the Settings window and /atw legend, the
-- folder loaded when the page is first opened, what shows and what does not, the samples that follow the settings, and the
-- 25 languages.

local MODULE = "AzerothThreatwarden_Legend"

before_boot(function(M) M.shipped = true end)   -- the switches as released: every part is there to explain

local function ATW() return AzerothThreatwarden end
local function Config() return ATW().Config end

local function set(path, value) Config():Set("account.settings." .. path, value) end

local function open()
	truthy(Mock.Slash("/atw legend"))
	local view = ATW().SettingsWindow.View()
	return view.built.legend, view
end

local function Folder() return Mock.moduleNs[MODULE] end

-- The keys of the rows on screen, in the cards of the tab on screen.
local function shownRows(page)
	local keys, byKey = {}, {}
	for _, card in ipairs(page.tabCards[page:Tab()] or {}) do
		if card:IsShown() then
			for _, r in ipairs(card.rows) do
				if r:IsShown() then
					local key = r.def.text or "(grid)"
					keys[#keys + 1], byKey[key] = key, r
				end
			end
		end
	end
	return byKey, keys
end

local function cardTitles(page)
	local titles = {}
	for _, card in ipairs(page.tabCards[page:Tab()] or {}) do
		if card:IsShown() then titles[card.def.title] = true end
	end
	return titles
end

local function has(list, value)
	for _, v in ipairs(list) do
		if v == value then return true end
	end
	return false
end

-- Every function the legend looks at, on.
local function everything()
	for _, row in ipairs(ATW().FeatureToggles.LIST) do
		if row.id ~= "announce" and row.id ~= "news" then Config():Set(row.path, true) end
	end
	set("plates.riskColour", true)
end

describe("the folder of the legend", function()
	it("is not loaded at the login", function()
		isNil(Folder())
		falsy(has(Mock.addonCalls.loaded or {}, MODULE))
	end)

	it("says in its TOC that the game loads it on demand", function()
		eq(C_AddOns.GetAddOnMetadata(MODULE, "LoadOnDemand"), "1")
		eq(C_AddOns.GetAddOnMetadata(MODULE, "Dependencies"), "AzerothThreatwarden")
	end)

	it("is loaded once, by /atw legend, which opens the page of the Settings window", function()
		local page, view = open()
		truthy(ATW().SettingsWindow.IsShown())
		eq(view.pageId, "legend")
		eq(view.pager:Active(), "legend")
		truthy(page.tabs, "the folder drew the page")
		truthy(Folder())
		ATW().Window:OpenPage("about")
		open()
		local times = 0
		for _, name in ipairs(Mock.addonCalls.loaded) do
			if name == MODULE then times = times + 1 end
		end
		eq(times, 1)
		eq(#Mock.errors, 0)
	end)

	it("is the third page of the selector, before Info", function()
		local _, view = open()
		local order = {}
		for i, id in ipairs(view.pager.order) do order[i] = id end
		eq(table.concat(order, " "), "settings features legend about")
	end)

	it("is remembered as the page seen last", function()
		open()
		eq(Config():Get("char.ui.lastPage"), "legend")
		ATW().SettingsWindow.Close()
		ATW().SettingsWindow.Open()
		eq(ATW().SettingsWindow.View().pageId, "legend")
		eq(#Mock.errors, 0)
	end)
end)

describe("the five tabs", function()
	it("shows the states first, with the thresholds of the player", function()
		local page = open()
		eq(page:Tab(), "states")
		local rows = shownRows(page)
		eq(rows.ST_SAFE.text:GetText(), "You are below your Warning threshold (now 82%).")
		contains(rows.ST_DANGER.text:GetText(), "From 91%;")
		eq(rows.ST_SAFE.samples[1]:GetState(), "safe")
		eq(rows.ST_WARD.samples[1]:GetState(), "ward")
		set("monitor.warning", 70)
		eq(rows.ST_SAFE.text:GetText(), "You are below your Warning threshold (now 70%).")
		eq(#Mock.errors, 0)
	end)

	it("draws every row of every tab, with a sentence and no key left in it", function()
		everything()
		local page = open()
		local shown = page:Shown()
		eq(table.concat(shown, " "), "states combat plates vigil after")
		local total = 0
		for _, id in ipairs(shown) do
			page:Select(id)
			eq(page:Tab(), id)
			eq(page.tabs:Active(), id)
			local _, keys = shownRows(page)
			truthy(#keys > 0, id)
			for _, card in ipairs(page.tabCards[id]) do
				truthy(card:IsShown(), id .. " " .. card.def.title)
				for _, r in ipairs(card.rows) do
					truthy(r:IsShown(), id .. " " .. tostring(r.def.text))
					truthy(r:GetHeight() > 0, id .. " " .. tostring(r.def.text))
					if r.text then
						local text = r.text:GetText()
						falsy(text == r.def.text, "no text for " .. r.def.text)
						falsy(text:find("%%[ds]"), r.def.text .. ": " .. text)
					end
					total = total + 1
				end
			end
		end
		truthy(total > 120, "rows: " .. total)
		eq(#Mock.errors, 0)
	end)

	it("keeps the tab chosen last while the game runs", function()
		local page = open()
		page:Select("after")
		ATW().SettingsWindow.Close()
		page = open()
		eq(page:Tab(), "after")
	end)
end)

describe("only what the player can meet", function()
	it("has no tab of the nameplates with our nameplates off, and goes back to the first tab", function()
		local page = open()
		page:Select("plates")
		eq(page:Tab(), "plates")
		set("plates.enabled", false)
		eq(page:Tab(), "states")
		falsy(has(page:Shown(), "plates"))
		falsy(page.tabs.buttons.plates:IsShown(), "its segment is gone")
		for _, card in ipairs(page.tabCards.plates) do falsy(card:IsShown()) end
		set("plates.enabled", true)
		truthy(page.tabs.buttons.plates:IsShown())
		eq(#Mock.errors, 0)
	end)

	it("leaves out what a setting of the plates hides", function()
		local page = open()
		page:Select("plates")
		truthy(cardTitles(page).CARD_CAST)
		truthy(shownRows(page).LV_RED)
		isNil(shownRows(page).PL_RISK)
		set("plates.cast", false)
		set("plates.level", false)
		set("plates.riskColour", true)
		falsy(cardTitles(page).CARD_CAST)
		isNil(shownRows(page).LV_RED)
		truthy(shownRows(page).PL_RAID_BOSS)
		contains(shownRows(page).PL_RISK.text:GetText(), ATW().L["PLATES_RISK_COLOUR"])
		eq(#Mock.errors, 0)
	end)

	it("leaves the nameplates out when another nameplate addon stopped ours", function()
		ATW().Plates.stoppedBy = "Plater"
		local page = open()
		falsy(has(page:Shown(), "plates"))
	end)

	it("explains the heat map and the raid frames only while they are on", function()
		set("monitor.warning", 82)
		local page = open()
		page:Select("combat")
		isNil(shownRows(page).WI_RAID)
		set("heatmap.raidFrames", true)
		truthy(shownRows(page).WI_RAID)
	end)

	it("has no tab after the fight with the reports off", function()
		local page = open()
		truthy(has(page:Shown(), "after"))
		set("features.reports", false)
		falsy(has(page:Shown(), "after"))
		page:Select("states")
		isNil(shownRows(page).TR_DETECTED, "the letters D, C and E are in the reports")
	end)
end)

describe("the samples", function()
	it("follow the Marks setting: the word in place of the icon", function()
		local page = open()
		page:Select("combat")
		local tank = shownRows(page).MO_HOLDER.samples[1]
		set("marks", "text")
		truthy(tank:GetWidth() > 12, "the word is wider than the icon")
		set("marks", "both")
		eq(tank:GetWidth(), 12)
		eq(#Mock.errors, 0)
	end)

	it("follow the theme", function()
		everything()
		local page = open()
		for _, id in ipairs(page:Shown()) do page:Select(id) end
		set("theme", "aurora")
		set("theme", "warden")
		eq(#Mock.errors, 0)
	end)

	it("name the twelve call icons as the plates do", function()
		local page = open()
		page:Select("plates")
		local grid
		for _, card in ipairs(page.tabCards.plates) do
			if card.def.title == "CARD_CALLS" then grid = card.rows[1].samples[1] end
		end
		truthy(grid)
		eq(#grid.entries, #ATW().Assets.callIcons)
		eq(grid.entries[1].name:GetText(), ATW().L["CALL_ICON_" .. ATW().Assets.callIcons[1]:upper()])
	end)

	it("wrap under each other in a narrow window", function()
		local page, view = open()
		page:Select("combat")
		view.width = 270
		view:Layout()
		local row = shownRows(page).MO_TICKS
		truthy(row.stacked, "no room beside the bar: the sentence goes under it")
		view.width = 900
		view:Layout()
		falsy(row.stacked)
	end)
end)

describe("when the folder is not there", function()
	local function why(page)
		local card = page.cards[1]
		return card.items[1].region:GetText()
	end

	it("says to tick it", function()
		Mock.world.addons = { [MODULE] = false }
		local page = open()
		isNil(page.tabs)
		eq(why(page), ATW().L["NEWS_WHY_DISABLED"]:format("Azeroth Threatwarden: Legend"))
		eq(#Mock.errors, 0)
	end)

	it("says the folder comes from another version", function()
		Mock.ns.MODULES[MODULE] = 2
		local page = open()
		isNil(page.tabs)
		eq(why(page), ATW().L["CMD_VW_VERSION"]:format("Azeroth Threatwarden: Legend"))
		eq(Mock.ns.moduleState[MODULE], "version")
		eq(#Mock.errors, 0)
	end)

	it("says it cannot be opened when the client gives no reason", function()
		Mock.world.loadAnswer = "error"
		local page = open()
		eq(why(page), ATW().L["LEGEND_FAILED"])
	end)
end)

describe("the 25 languages of the legend", function()
	local function specifiers(text)
		local found = {}
		for spec in text:gsub("%%%%", ""):gmatch("%%[A-Za-z]") do found[#found + 1] = spec end   -- ASCII only: %a takes other bytes too
		return table.concat(found)
	end

	it("has every key of English in each, with the same %d and %s, and a review mark", function()
		C_AddOns.LoadAddOn(MODULE)   -- before the page: it lets go of the languages it does not draw
		local Legend = Folder()
		local codes = Legend.Languages()
		eq(#codes, 25)
		local English = Legend.Strings("enUS")
		eq(Legend.Review("enUS"), "source")
		for _, code in ipairs(codes) do
			local own = Legend.Strings(code)
			if code ~= "enUS" then eq(Legend.Review(code), "machine", code) end
			for key, text in pairs(English) do
				truthy(type(own[key]) == "string" and own[key]:find("%S"), code .. " lacks " .. key)
				eq(specifiers(own[key]), specifiers(text), code .. " " .. key)
				if specifiers(text) ~= "" then
					-- a format string: every percent sign is a specifier or doubled
					falsy(own[key]:gsub("%%%%", ""):gsub("%%[ds]", ""):find("%%"), code .. " " .. key)
				end
			end
			for key in pairs(own) do truthy(English[key], code .. " has " .. key) end
		end
		eq(#Mock.errors, 0)
	end)

	it("has a text of English for every row the page can draw", function()
		C_AddOns.LoadAddOn(MODULE)
		local Legend = Folder()
		local English = Legend.Strings("enUS")
		for _, tab in ipairs(Legend.TABS) do
			truthy(English[tab.key], tab.key)
			for _, card in ipairs(tab.cards) do
				truthy(English[card.title], card.title)
				if card.note then truthy(English[card.note], card.note) end
				for _, row in ipairs(card.rows) do
					if row.text then truthy(English[row.text], row.text) end
				end
			end
		end
	end)
end)
