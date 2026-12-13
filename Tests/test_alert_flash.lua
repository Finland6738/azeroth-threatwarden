-- The game icon flashes on critical alerts (M20.6, SPEC-11 §5, FL-01-FL-04, issue #209): Vigilwarden's UI/AlertFlash.lua
-- listens to ALERT_RAISED and calls Compat.FlashClient for `aggro`, `lost` and `danger` on the player, never for a demo or
-- muted alert, at most once every 10 s. The alerts here are raised with the table Data/Alerts.lua sends.

local MODULE = "AzerothThreatwarden_Vigilwarden"
local ENABLED = "account.settings.vigil.flash.enabled"

before_boot(function(M) M.features = { vigilwarden = true, alertflash = true } end)

local function ns() return Mock.ns end
local function Flash() return Mock.moduleNs[MODULE].flash end
local function set(path, value) truthy(ns().Config:Set(path, value), path) end
local function calls() return #Mock.flash.calls end
local function listeners() return ns().Bus.ListenerCount("ALERT_RAISED") end

local function alert(kind, subject, demo, muted)
	return { kind = kind, subject = subject or "self", demo = demo or false, muted = muted or false }
end
local function raise(...) ns().Bus.Emit("ALERT_RAISED", alert(...)) end

local function enable() set(ENABLED, true) end

describe("which alerts flash (FL-01, FL-02)", function()
	for _, kind in ipairs({ "aggro", "lost", "danger" }) do
		it("flashes once for " .. kind .. " about the player, until the player comes back", function()
			enable()
			raise(kind)
			eq(calls(), 1)
			eq(Mock.flash.calls[1].briefly, false)
			eq(Flash().stats.done, 1)
			eq(#Mock.errors, 0)
		end)
	end

	it("does not flash for another kind, another subject, the demo or a muted alert", function()
		enable()
		for _, kind in ipairs({ "warning", "margin", "pet", "other", "mob" }) do raise(kind) end
		raise("aggro", "other")
		raise("danger", "pet")
		raise("aggro", "self", true)
		raise("aggro", "self", false, true)
		eq(calls(), 0)
		raise("aggro")
		eq(calls(), 1, "none of those started the cooldown")
	end)

	it("flashes even with the window, visual and sound channels of the alerts off", function()
		enable()
		set("account.settings.alerts.window", false)
		set("account.settings.alerts.visual", false)
		raise("aggro")
		eq(calls(), 1)
	end)

	it("flashes for a real alert of a pull, not for a warning", function()
		enable()
		local pull = Fight.new{
			player = { class = "MAGE", role = "DAMAGER", ranged = true },
			party = { { key = "tank", role = "TANK" } },
			mobs = { { key = "boss", tokens = { "target" } } },
		}
		pull:start():threat("boss", "tank", 1000):threat("boss", "player", 500)
		pull:to(1)
		pull:aggro("boss", "player")
		pull:to(3)
		eq(calls(), 1)
	end)
end)

describe("at most one every 10 s (FL-03)", function()
	before_boot(function(M) M.features = { vigilwarden = true, alertflash = true } end)

	it("drops one within 10 s, whatever its kind, and does not queue it", function()
		enable()
		raise("danger")
		Mock.Advance(9.9)
		raise("aggro")
		eq(calls(), 1)
		eq(Flash().stats.held, 1)
		Mock.Advance(0.1)
		eq(calls(), 1, "nothing was queued")
		raise("lost")
		eq(calls(), 2)
		eq(Flash().GAP, 10)
	end)

	it("counts a failed call and does not start the cooldown for it", function()
		enable()
		Mock.flash.fail = true
		raise("aggro")
		eq(Flash().stats.failed, 1)
		Mock.flash.fail = false
		raise("aggro")
		eq(calls(), 1)
		eq(#Mock.errors, 0)
	end)

	it("counts a missing function as a failure and says it in /atw debug", function()
		T.boot(function(M)
			M.features = { vigilwarden = true, alertflash = true }
			M.Remove("FlashClientIcon")
		end)
		enable()
		raise("aggro")
		eq(Flash().stats.failed, 1)
		contains(table.concat(Flash().DebugLines(), "\n"), "ui.FlashClientIcon missing, 0 done, 0 held by the cooldown, 1 failed")
		eq(#Mock.errors, 0)
	end)
end)

describe("off, nothing listens (VW-08)", function()
	it("is off by default: no listener and no flash", function()
		local before = listeners()
		raise("aggro")
		eq(calls(), 0)
		enable()
		eq(listeners(), before + 1)
		set(ENABLED, false)
		eq(listeners(), before)
		raise("aggro")
		eq(calls(), 0)
	end)

	it("stops with the module's setting and starts again", function()
		enable()
		local on = listeners()
		set("account.settings.vigil.enabled", false)
		eq(listeners(), on - 1)
		raise("aggro")
		eq(calls(), 0)
		set("account.settings.vigil.enabled", true)
		eq(listeners(), on)
	end)

	it("never listens with the switch off, even with its setting on", function()
		T.boot(function(M) M.features = { vigilwarden = true, alertflash = false } end)
		local before = listeners()
		enable()
		eq(listeners(), before)
		raise("aggro")
		eq(calls(), 0)
	end)

	it("never listens without the module", function()
		T.boot(function(M)
			M.features = { vigilwarden = true, alertflash = true }
			M.addons = { [MODULE] = false }
		end)
		enable()
		raise("aggro")
		eq(calls(), 0)
	end)
end)
