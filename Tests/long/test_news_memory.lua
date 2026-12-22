-- The memory of the What's new popup's folder once it is loaded (M25.5, SPEC-13 §7, SPEC-08 §8): the folder is not in the 5 400 KB
-- of the addon after loading (the game does not load it at the login: test_memory.lua does not either), but once the core has
-- loaded it the client keeps it until the next /reload, so it has its own limit, 1.3 times what is measured (the rule of M8.6).
-- Offline numbers on the mock client, whose frames are Lua tables much larger than the game's: they compare versions.

-- Measured 2026-12-21 on the mock client: 171 KB loaded (the data, the texts of the 25 languages as functions, the code), 425 KB
-- with the window built and every page drawn in English, 327 KB after the other builders are let go and Greek is shown. The limit
-- is 1.3 times the greatest: 553 KB. It is the folder's own: the 5 400 KB of the addon after loading do not count it (it is not
-- loaded at the login) and no existing limit was raised.
local MEASURED_KB, LIMIT_KB = 425, 553
local MODULE = "AzerothThreatwarden_News"

before_boot(function(M)
	M.features = { news = true }
	M.world.measureMemory = true
end)

describe("the memory of the What's new folder (SPEC-13 §7)", function()
	it("takes about what it was measured to, loaded, with the window built, drawn on every page, and in the longest language", function()
		local ns = Mock.ns
		local core = Mock.memory.loaded - Mock.memory.before
		T.log(("the addon after loading: %.0f KB (without the folder)"):format(core))
		local before = T.memoryKB()
		truthy(C_AddOns.LoadAddOn(MODULE))
		local News = Mock.moduleNs[MODULE]
		local files = T.memoryKB() - before
		truthy(News.Show({ News.RELEASES[1], News.RELEASES[2], News.RELEASES[3] }, true))
		Mock.Advance(1, 0.05)
		local f = News.frame
		for page = 1, #News.state.details do f.next:Click() end
		News.Show({ News.RELEASES[2] }, false)   -- 0.24.0, whose first piece has a detail page (since v1.0.0 the newest has none)
		f.summary.rows[1]:Click()
		collectgarbage("collect")
		collectgarbage("collect")
		local window = T.memoryKB() - before
		T.log(("the folder: %.0f KB loaded (data, texts of English, code), %.0f KB with the window built and drawn; the limit is %d")
			:format(files, window, LIMIT_KB))
		-- another language: only English and that one are built, then the others are let go
		ns.Locale.Active = function() return "elGR" end
		News.Show({ News.RELEASES[3] }, false)
		News.Release()
		collectgarbage("collect")
		collectgarbage("collect")
		local greek = T.memoryKB() - before
		T.log(("with Greek too: %.0f KB"):format(greek))
		eq(LIMIT_KB, math.ceil(MEASURED_KB * 1.3), "the limit is 1.3 times what was measured")
		truthy(window <= LIMIT_KB, ("%.0f KB of the folder, the limit is %d"):format(window, LIMIT_KB))
		truthy(greek <= LIMIT_KB, ("%.0f KB of the folder with Greek, the limit is %d"):format(greek, LIMIT_KB))
		eq(#Mock.errors, 0)
	end)
end)
