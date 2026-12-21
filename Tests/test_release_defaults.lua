-- What a player gets from `v0.23.0` without touching anything (M23.R, SPEC-09 Q151): the developer's switches as they
-- ship (`ccannounce`, `poolalert` and `featuretoggles` on since this version), the player's own settings as they are in a
-- new installation and in data saved by `v0.22.0`. The crowd control announcement and the ground pool alert stay off,
-- the button of the *Features* page does not turn them on, and nothing reaches the chat. The counts are those that
-- docs/checklists/M23.md and release.md tell the owner to expect in `/atw debug`.

local function ATW() return AzerothThreatwarden end
local function FT() return ATW().FeatureToggles end
local function get(id) return ATW().Config:Get(FT().Get(id).path) end
local function frame() Mock.Advance(0.02, 0.02) end

-- Data as `v0.22.0` wrote it: the same schemas, none of the keys of M23 and M24, two choices of the player's own.
local function savedBy022()
	return {
		AzerothThreatwardenDB = { schema = 9, settings = { theme = "warden", vigil = { enabled = true } } },
		AzerothThreatwardenCharDB = { schema = 3 },
	}
end

local function shipped(saved)
	return function(M)
		M.shipped = true
		M.chat.expected = true
		M.group.Set({ members = { { key = "mate", class = "PRIEST" } } })
		if saved then M.saved = saved() end
	end
end

local function crowdControl()
	Mock.control.Add()
	frame()
	Mock.Advance(1)
end

-- The two clicks of *Turn on all but the optional*, and every frame it takes.
local function pressButton()
	ATW().SettingsWindow.Open("features")
	local view = ATW().SettingsWindow.View()
	view:Refresh()
	view.features.all:Click()
	view.features.all:Click()
	truthy(FT().Running(), "the button was not asked")
	local frames = 0
	while FT().Running() and frames < 80 do frame() frames = frames + 1 end
	falsy(FT().Running())
end

local function silent(when)
	eq(get("announce"), false, when)
	eq(get("pool"), false, when)
	falsy(Mock.ns.ControlNotice.Listening(), when)
	eq(Mock.Listeners("LOSS_OF_CONTROL_ADDED"), 0, when)
	crowdControl()
	eq(Mock.chat.calls, 0, when)
end

for _, case in ipairs({ { "a new installation" }, { "data saved by v0.22.0", savedBy022 } }) do
	describe("the announcement and the pool alert with " .. case[1] .. " (SPEC-09 Q151, ADR 0033)", function()
		before_boot(shipped(case[2]))

		it("are in this version and off", function()
			for _, name in ipairs({ "ccannounce", "poolalert", "featuretoggles" }) do truthy(ATW().Features.On(name), name) end
			falsy(FT().Why("announce"))
			falsy(FT().Why("pool"))
			silent("after the login")
			eq(#Mock.errors, 0)
		end)

		it("stay off through the button of the Features page, a fight and a /reload", function()
			pressButton()
			Mock.combat.Enter()
			silent("in a fight")
			Mock.combat.Leave()
			Mock.Reload()
			silent("after a /reload")
			eq(#Mock.errors, 0)
		end)
	end)
end

-- Without this the silence above could be that of a client that never sends.
describe("the player's own switch for the announcement, with the shipped switches", function()
	before_boot(shipped())

	it("sends one message for a crowd control, and none before", function()
		crowdControl()
		eq(Mock.chat.calls, 0)
		truthy(FT().Set("announce", true))
		Mock.Advance(11)
		crowdControl()
		eq(Mock.chat.calls, 1)
	end)
end)

describe("what /atw debug says with the shipped switches and the defaults (docs/checklists)", function()
	before_boot(shipped())

	it("counts 25 functions working (M23.md, M25.md)", function()
		local lines = FT().DebugLines()
		eq(lines[1], "functions: 40, working: 25")
		eq(lines[2], "turned off by the player: 0")
		contains(lines[4], "waiting for another one: 2 · rest (near), click (near)")
		eq(lines[5], "not available: 3 · coachFlee (version), timeToPull (version), preAggro (version)")
	end)

	it("lists exactly three developer switches as off, `news` being on since v0.24.0 (release.md 1.5)", function()
		contains(ATW().Diagnostics.Report(), "off: coachflee, preaggro, timetopull\n")
	end)
end)
