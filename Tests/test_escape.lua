-- UI/Widgets/Escape.lua (M18.11, ADR 0040): one press of Escape closes one window of the addon, the last opened first; a
-- dialog, a menu or the Settings before the windows. The mock does what the client does: every shown frame named in
-- UISpecialFrames is hidden at once (Mock.PressEscape).

before_boot(function(M)
	M.features = { zeroclutter = false, monitor = true, recording = true, reports = true }
end)

local function W() return AzerothThreatwarden.Window end
local function R() return AzerothThreatwarden.ReportsWindow end
local function SW() return AzerothThreatwarden.SettingsWindow end

-- which of the three windows are on screen
local function open()
	local out = {}
	if W():IsShown() then out[#out + 1] = "monitor" end
	if R().IsShown() then out[#out + 1] = "reports" end
	if SW().IsShown() then out[#out + 1] = "settings" end
	return table.concat(out, " ")
end

local function record()
	local S, St = Mock.ns.Session, Mock.ns.Storage
	local s = S.New{ id = "e-1", started = 1767225600, rec = {} }
	S.AddUnit(s, { name = "Testchar", token = "player", me = true }, 0)
	S.AddEvent(s, 0, "C", 0, 0, 0, "1")
	S.Join(s)
	s.state, s.ended, s.dur, s.fight = "complete", "combat", 100, 100
	St.Add(s)
	St.Closed(s, true)
end

describe("Escape", function()
	it("is one name in UISpecialFrames, whatever is open", function()
		W():Open()
		R().Open()
		SW().Open()
		local names = 0
		for _, name in ipairs(UISpecialFrames) do
			if name:find("^AzerothThreatwarden") then names = names + 1 end
		end
		eq(names, 1)
	end)

	it("closes one window at a press: the Settings first, then the last opened", function()
		W():Open()
		R().Open()
		SW().Open()
		eq(open(), "monitor reports settings")
		Mock.PressEscape()
		eq(open(), "monitor reports")
		Mock.PressEscape()
		eq(open(), "monitor")
		Mock.PressEscape()
		eq(open(), "")
		eq(Mock.PressEscape(), 0, "with nothing open the key is not taken")
		eq(#Mock.errors, 0)
	end)

	it("follows the order of opening, not the order of building", function()
		R().Open()
		W():Close()
		W():Open()
		Mock.PressEscape()
		eq(open(), "reports")
	end)

	it("counts a window asked for again as the last opened", function()
		W():Open()
		R().Open()
		W():Open()
		Mock.PressEscape()
		eq(open(), "reports")
	end)

	it("keeps a window that a rule opened under the player's own", function()
		W():Close()
		R().Open()
		Mock.combat.Enter()
		truthy(W():IsShown())
		Mock.PressEscape()
		eq(open(), "monitor")
		Mock.combat.Leave()
	end)

	it("leaves the others their turn when a window is closed by its button", function()
		W():Open()
		R().Open()
		R().frame.title.close:Click()
		Mock.PressEscape()
		eq(open(), "")
	end)

	it("closes the dialog of a deletion before its window", function()
		record()
		R().Open()
		R().View().deleteAll:Click()
		local d = Mock.ns.DeleteBox.Frame(R().frame)
		truthy(d:IsShown())
		Mock.PressEscape()
		falsy(d:IsShown())
		eq(open(), "monitor reports")
		eq(#AzerothThreatwardenDB.sessions, 1)
		Mock.PressEscape()
		eq(open(), "monitor")
	end)

	it("works in a fight", function()
		W():Open()
		R().Open()
		Mock.combat.Enter()
		Mock.PressEscape()
		eq(open(), "monitor")
		Mock.PressEscape()
		eq(open(), "")
		Mock.combat.Leave()
		deepEq(Mock.taint, {})
		eq(#Mock.errors, 0)
	end)

	it("closes nothing when the whole interface is hidden", function()
		W():Open()
		R().Open()
		UIParent:Hide()
		UIParent:Show()
		eq(open(), "monitor reports")
		Mock.PressEscape()
		eq(open(), "monitor")
	end)
end)
