-- The memory after loading does not hang on what ran before in the same Lua state (Tests/lib/harness.lua, H.boot; ADR 0010,
-- update of 2026-12-26). This file has one test, so that in a process of its own the client it starts on is the first.
describe("the memory after loading", function()
	before_boot(function(M) M.world.measureMemory = true end)

	it("is the same on the first client of a process and on a later one", function()
		local first = Mock.memory.loaded - Mock.memory.before
		T.boot()
		local later = Mock.memory.loaded - Mock.memory.before
		-- the lists of the harness that the first client would count weigh about 20 KB
		near(first, later, 4, ("%.1f KB, then %.1f KB"):format(first, later))
	end)
end)
