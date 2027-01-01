-- Every place of the addon that writes the name of a player, pet or mob gives it the font of its script (ADR 0035): the
-- monitor's rows, header and tank line, the Dungeon Focus list and bar, the tooltips, the reports, the timeline, the
-- replay, the analytics, the alerts and tips of the coach strip, the export box and the Vigilwarden panel. The names are
-- invented. The rows are reused: a Cyrillic name that gives way to a Latin one goes back to the interface's font.

-- Written for the layout without zero-clutter (on from v0.9.0): these tests turn it off.
before_boot(function(M)
	M.features = { zeroclutter = false, monitor = true, multitarget = true, profiles = false, alerts = true, coach = true,
		recording = true, reports = true, analytics = true, timeline = true, replay = true, export = true }
end)

local function Th() return Mock.ns.Theme end
local function TL() return Mock.ns.ThreatList end
local function V() return TL().view end
local function F() return V().focus end
local function Tip() return Mock.ns.Widgets.Tooltip end
local function file(fs) return (fs:GetFontObject():GetFont():match("([^\\]+)$")) end

local CYR, KOR, HAN, KANA, POL = "Игорь-Иванов-Аргент", "김철수-박-서버", "雷霆之王", "ヴァリアン", "Łukasz-Żółć-Wałbrzych"

local function pull(party, mobs)
	return Fight.new{
		player = { class = "MAGE", role = "DAMAGER", ranged = true },
		party = party or {
			{ key = "tank", role = "TANK", name = CYR },
			{ key = "healer", class = "PRIEST", role = "HEALER", name = "Sela" },
			{ key = "rogue", class = "ROGUE", role = "DAMAGER", name = KOR },
		},
		mobs = mobs or { { key = "boss", tokens = { "target" }, classification = "worldboss", name = HAN } },
	}
end

local function shownRows()
	local out = {}
	for _, w in ipairs(V().widgets) do
		if w:IsShown() and w.data then out[#out + 1] = w end
	end
	return out
end

local function rowOf(name)
	for _, w in ipairs(shownRows()) do
		if w.name:GetText() == name then return w end
	end
end

local function startFight(p)
	p = p or pull()
	p:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 500, scaled = 50 })
		:threat("boss", "rogue", { raw = 300, scaled = 30 }):threat("boss", "healer", { raw = 100, scaled = 10 })
	p:to(2)
	return p
end

describe("the monitor", function()
	it("draws each row's name in the font of its script", function()
		startFight()
		eq(file(rowOf(CYR).name), "NotoSans-Medium.ttf")
		eq(file(rowOf(KOR).name), "NotoSansKR-Regular.ttf")
		eq(rowOf("Sela").name:GetFontObject(), Th().Font("Row"), "an ordinary name keeps the interface's font")
		eq(rowOf(KOR).name:GetFontObject():GetFont():match("Media") ~= nil, true)
	end)

	it("draws the mob's name in the header in its own font, and the tank's name in the tank line", function()
		startFight()
		eq(V().mob:GetText(), HAN)
		eq(file(V().mob), "NotoSansSC-Regular.ttf")
		contains(V().tank:GetText(), CYR)
		eq(file(V().tank), "NotoSans-Medium.ttf")
	end)

	it("takes the Latin font back when a row is reused for an ordinary name", function()
		local p = pull()
		startFight(p)
		local row = rowOf(CYR)
		eq(file(row.name), "NotoSans-Medium.ttf")
		-- the tank dies: the row goes, the widgets are reused for the others
		p:at(3):die("tank"):die("rogue")
		p:to(5)
		for _, w in ipairs(V().widgets) do
			if w:IsShown() and w.data then
				local want = w.name:GetText() == "Sela" and Th().Font("Row") or nil
				if want then eq(w.name:GetFontObject(), want) end
			end
		end
		-- the mob changes for one with a Latin name and the Cyrillic holder comes back on the same widgets
		for _, w in ipairs(V().widgets) do
			if w.name:GetText() ~= nil and w.name:GetText():find("[\128-\255]") then
				Th().SetNameText(w.name, "Bram")
				eq(w.name:GetFontObject(), Th().Font("Row"))
				Th().SetNameText(w.name, CYR)
				eq(file(w.name), "NotoSans-Medium.ttf")
			end
		end
	end)

	it("follows a change of the interface's language, of the font setting and of the theme", function()
		startFight()
		local row = rowOf(KOR)
		Mock.ns.Config:Set("account.settings.font", "game")
		eq(file(row.name), "NotoSansKR-Regular.ttf", "on a Latin client the game's Korean file is not trusted")
		Mock.ns.Config:Set("account.settings.font", "addon")
		Th().Apply("aurora")
		eq(file(row.name), "NotoSansKR-Regular.ttf")
		eq(file(rowOf(CYR).name), "NotoSans-Medium.ttf")
	end)

	it("writes the same names without a new write or an allocation when nothing changes", function()
		-- as test_threat_list.lua measures it: the monitor alone (the Dungeon Focus allocates for its own list)
		boot(function(M) M.features = { zeroclutter = false, monitor = true, multitarget = false, profiles = false } end)
		startFight()
		for _ = 1, 20 do V():Redraw() end
		local writes = V().writes
		local grown = math.huge
		for _ = 1, 3 do
			collectgarbage("collect")
			collectgarbage("stop")
			local before = collectgarbage("count")
			for _ = 1, 300 do V():Redraw() end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		eq(V().writes, writes)
		truthy(grown < 4, "grew by " .. grown .. " KB")
	end)

	it("never reads a secret name", function()
		local p = pull()
		p:secrets{ identity = true }
		startFight(p)
		eq(V().mob:GetText(), "Unknown mob")
		eq(#Mock.errors, 0)
	end)
end)

describe("the tooltips of the addon", function()
	it("draw a name in its script's font on every line, and the next tooltip goes back", function()
		local owner = CreateFrame("Frame")
		Tip().Show(owner, { "Gorrak", "Held by: " .. CYR, "Next: " .. KOR })
		local f = Tip().Frame()
		eq(f.lines[1]:GetFontObject(), Th().Font("BodyMedium"))
		eq(file(f.lines[2]), "NotoSans-Regular.ttf")
		eq(file(f.lines[3]), "NotoSansKR-Regular.ttf")
		Tip().Show(owner, { "Gorrak", "Held by: Bram", "Next: Kor" })
		eq(f.lines[2]:GetFontObject(), Th().Font("Body"))
		eq(f.lines[3]:GetFontObject(), Th().Font("Body"))
		Tip().Show(owner, { HAN, "x" })
		eq(file(f.lines[1]), "NotoSansSC-Regular.ttf", "the title keeps its medium role: one weight for the Han font")
	end)

	it("show the name of the row's holder in the tooltip of a row", function()
		startFight()
		local row = rowOf(KOR)
		Mock.RunScript(row, "OnEnter")
		local lines = Tip().Frame().lines
		local found = false
		for _, fs in ipairs(lines) do
			if fs:IsShown() and (fs:GetText() or ""):find(KOR, 1, true) then
				found = true
				eq(file(fs), "NotoSansKR-Regular.ttf")
			end
		end
		truthy(found)
		Mock.RunScript(row, "OnLeave")
	end)
end)

describe("the menu of a row", function()
	it("draws the unit's name in its header in the font of its script, and the next menu's in the plain font", function()
		startFight()
		local Menu = Mock.ns.Widgets.Menu
		local function header(name)
			local items = TL().RowMenu(rowOf(name).data)
			notNil(items, name)
			Menu.Show(rowOf(name), items)
			local label = Menu.frame.rows[1].label
			eq(label:GetText(), name)
			return label
		end
		eq(file(header(CYR)), "NotoSans-Regular.ttf")
		eq(file(header(KOR)), "NotoSansKR-Regular.ttf")
		eq(header("Sela"):GetFontObject(), Th().Font("Body"))
		Menu.Hide()
	end)
end)

describe("the Dungeon Focus", function()
	local function open()
		truthy(Mock.ns.FocusList.SetOpen(true))
		V():Layout(380, 320)
	end

	it("draws the mobs' names and the holders' names in their fonts", function()
		local p = Fight.new{
			player = { class = "MAGE", role = "DAMAGER" },
			party = { { key = "tank", class = "WARRIOR", role = "TANK", name = CYR },
				{ key = "rogue", class = "ROGUE", role = "DAMAGER", name = "Kor" } },
			mobs = { { key = "boss", tokens = { "target" }, name = "Gorrak" },
				{ key = "loose", tokens = { "nameplate1" }, name = KOR },
				{ key = "close", tokens = { "nameplate2" }, name = HAN },
				{ key = "calm", tokens = { "nameplate3" }, name = KANA } },
		}
		p:at(0):start():threat("boss", "tank", 1000):threat("boss", "player", { raw = 300, scaled = 30 })
			:threat("loose", "rogue", 500):threat("loose", "tank", { raw = 100, scaled = 20 })
			:threat("close", "tank", 1000):threat("close", "rogue", { raw = 950, scaled = 95 })
			:threat("calm", "tank", 1000):threat("calm", "rogue", { raw = 100, scaled = 8 })
		p:to(4)
		open()
		local seen = {}
		for _, w in ipairs(F().rows) do
			if w:IsShown() and w.key then
				seen[w.name:GetText()] = w
				local holder = w.holder:IsShown() and w.holder:GetText() or nil
				if holder == CYR then eq(file(w.holder), "NotoSans-Regular.ttf") end
			end
		end
		eq(file(seen[KOR].name), "NotoSansKR-Regular.ttf")
		eq(file(seen[HAN].name), "NotoSansSC-Regular.ttf")
		eq(file(seen[KANA].name), "NotoSansJP-Regular.ttf")
		eq(seen.Gorrak.name:GetFontObject(), Th().Font("Row"))
		local cyr = false
		for _, w in pairs(seen) do
			if w.holder:IsShown() and w.holder:GetText() == CYR then cyr = true end
		end
		truthy(cyr, "a holder with a Cyrillic name is on the list")
	end)
end)

describe("the coach strip", function()
	local function strip() return V().strip end

	it("draws an alert that names a unit in the font of the name's script, and the next one in the plain font", function()
		startFight()
		local tank = rowOf(CYR).data.record
		local rogue = rowOf(KOR).data.record
		local sela = rowOf("Sela").data.record
		local function raise(record)
			Mock.ns.Bus.Emit("ALERT_RAISED", { kind = "lost", severity = 2, state = "DANGER", subject = "other",
				unitKey = "u", otherKey = record.unitKey, mobKey = "m", message = "ALERT_LOST", args = {},
				category = "detected", confidence = "high", at = Mock.ns.Compat.Now(), muted = false, demo = false,
				window = true, visual = true, sound = false })
			Mock.Advance(0.1)
		end
		raise(tank)
		contains(strip().text:GetText(), CYR)
		eq(file(strip().text), "NotoSans-Medium.ttf")
		-- a new alert of the same severity replaces it once the first one is over
		Mock.Advance(Mock.ns.Alerts.HOLD + 1)
		raise(rogue)
		contains(strip().text:GetText(), KOR)
		eq(file(strip().text), "NotoSansKR-Regular.ttf")
		Mock.Advance(Mock.ns.Alerts.HOLD + 1)
		raise(sela)
		contains(strip().text:GetText(), "Sela")
		eq(strip().text:GetFontObject(), Th().Font("Row"))
		eq(#Mock.errors, 0)
	end)
end)

-- The places that write a name, found with grep (the list is in the pull request): a call that writes a name with a plain
-- SetText again would bring the boxes back, so each one is looked for by its text in its file.
describe("every place that writes a name goes through Theme.SetNameText", function()
	local PLACES = {
		["AzerothThreatwarden/UI/ThreatList.lua"] = { "setName(view, w.name, unitLabel(rec))", "setName(view, view.mob, title)",
			"setName(view, view.tank, tank)" },
		["AzerothThreatwarden/UI/FocusList.lua"] = { "setName(self, w.name, name)", "setName(self, w.holder,",
			"setName(self, self.barWord, word)" },
		["AzerothThreatwarden/UI/Widgets/Tooltip.lua"] = { "Theme.SetNameText(fs, tostring(entry), " },
		["AzerothThreatwarden/UI/Widgets/Controls.lua"] = { "Theme.SetNameText(row.label, item.text or \"\")" },
		["AzerothThreatwarden_Reports/UI/ReportsTable.lua"] = { "Theme.SetNameText(row.enemy,", "Theme.SetNameText(row.place,",
			"Theme.SetNameText(row.when,", "Theme.SetNameText(row.date," },
		["AzerothThreatwarden_Reports/UI/Reports.lua"] = { "Theme.SetNameText(card.title,",
			"Theme.SetNameText(card.headline,", "Theme.SetNameText(row.name, name)", "Theme.SetNameText(row.sub,",
			"Theme.SetNameText(head.title,", "Theme.SetNameText(head.headlines,", "Theme.SetNameText(row.label, r.label)",
			"Theme.SetNameText(row.value, r.text)", "Theme.SetNameText(card.cause,", "Theme.SetNameText(card.relative," },
		["AzerothThreatwarden_Reports/UI/Analytics.lua"] = { "Theme.SetNameText(row.name,", "Theme.SetNameText(compare.title, title)",
			"Theme.SetNameText(compare.context,", "Theme.SetNameText(compare.notes," },
		["AzerothThreatwarden_Reports/UI/Timeline.lua"] = { "Theme.SetNameText(fs, str, font)", "Theme.SetNameText(self.note," },
		["AzerothThreatwarden_Reports/UI/ReplayWindow.lua"] = { "Theme.SetNameText(f.bar.subtitle,", "Theme.SetNameText(row.text,",
			"Theme.SetNameText(w.name,", "Theme.SetNameText(w.reading,", "Theme.SetNameText(line.text, text,",
			"Theme.SetNameText(f.events.note," },
		["AzerothThreatwarden_Reports/UI/ExportBox.lua"] = { "Theme.SetNameText(f.title," },
		["AzerothThreatwarden/UI/Widgets/Core.lua"] = { 'Theme.TextFont("MonoSmall", self.text,' },
		["AzerothThreatwarden/UI/CoachStrip.lua"] = { "Theme.SetNameText(self.text, text)", "Theme.SetNameText(label, name)" },
		["AzerothThreatwarden_Vigilwarden/UI/VigilPanel.lua"] = { "setName(line.name, name)" },
	}
	for path, needles in pairs(PLACES) do
		it(path, function()
			local source = readFile(path)
			notNil(source, path)
			for _, needle in ipairs(needles) do
				truthy(source:find(needle, 1, true), path .. " lost: " .. needle)
			end
		end)
	end

	it("leaves RaidOverlay and the cursor threat alone: they write no name", function()
		for _, path in ipairs({ "AzerothThreatwarden/UI/RaidOverlay.lua", "AzerothThreatwarden_Vigilwarden/UI/CursorThreat.lua",
			"AzerothThreatwarden_Vigilwarden/UI/GroupRange.lua" }) do
			local source = readFile(path)
			notNil(source, path)
			falsy(source:find("UnitName", 1, true) or source:find("unitName", 1, true), path)
		end
	end)
end)
