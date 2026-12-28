-- M26.2 (ADR 0039): what gave room in the memory without changing what the player sees. A path of one name of
-- Core/Compat.lua has no table of its own, and the tokens of the plates and the words of the recordings are one table
-- each, which the parts that share them only read.
before_boot(function(M) M.shipped = true end)

local WORDS = { S = "secret", E = "error", M = "missing", U = "no-unit", X = "other", T = "stale" }
local ALERTS = { w = "warning", d = "danger", a = "aggro", m = "margin", l = "lost", p = "pet", o = "other" }

local function registryIsWhole()
	local Plates = Mock.ns.Plates
	eq(#Plates.TOKEN_LIST, Plates.TOKENS)
	for i = 1, Plates.TOKENS do
		eq(Plates.TOKEN_LIST[i], "nameplate" .. i)
		eq(Plates.TOKEN_INDEX["nameplate" .. i], i)
	end
	local entries = 0
	for _ in pairs(Plates.TOKEN_INDEX) do entries = entries + 1 end
	eq(entries, Plates.TOKENS)
end

describe("a path of one name (Core/Compat.lua)", function()
	it("is looked up at every call, as a dotted one is", function()
		local Resolve = Mock.ns.Compat.Resolve
		isNil(Resolve("AztwTestGlobal"))
		AztwTestGlobal = 7            -- appears after the first look
		eq(Resolve("AztwTestGlobal"), 7)
		AztwTestGlobal = { inside = 8 }
		eq(Resolve("AztwTestGlobal").inside, 8)
		eq(Resolve("AztwTestGlobal.inside"), 8)
		eq(Resolve("AztwTestGlobal.inside"), 8)
		AztwTestGlobal = nil
		isNil(Resolve("AztwTestGlobal"))
		isNil(Resolve("AztwTestGlobal.inside"))
		isNil(Resolve(""))
		isNil(Resolve(nil))
	end)
end)

describe("the shared tables", function()
	it("give the words of the codes, and stay as they are", function()
		local Session = Mock.ns.Session
		deepEq(Session.REASON_WORD, WORDS)
		deepEq(Session.ALERT_NAME, ALERTS)
		for name, code in pairs(Session.ALERT_CODE) do eq(Session.ALERT_NAME[code], name) end
	end)

	it("give the proximity the tokens of the registry", function()
		truthy(Mock.ns.Proximity.enabled, "the proximity is on as shipped")
		registryIsWhole()
		Mock.Reload()
		Mock.Advance(2)
		registryIsWhole()
	end)
end)
