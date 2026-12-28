-- Work: the long builds as jobs of AzerothLib-Jobs-1.0 (SPEC-01 §5, ARC-07; ADR 0022, 0039). Lua 5.1. Threatwarden's own.
--
--   Work.Jobs()            the addon's one Jobs object, nil without the library: one object, so that one limit covers
--                          everything the addon does in a frame
--   Work.Build(id, build)  one build over the recording `id`, the same steps for each (a template method): still wanted?,
--                          Storage.Decode, compute, a frame of its own for the result, done. -> the handle of the job.
--       build.on()                     the switch of the function, asked again in every frame
--       build.compute(s, d, step, pause)   the result, from the decoded rows and events `d`; calls `step` once per small
--                                      unit, or pause() after a larger one
--       build.done(result, why, text)  called once in every case: the result, or nil and "unknown", "recording", "off",
--                                      "error" (with the cleaned text) or what Storage.Decode says
--   Work.Run(build)        what every job of ours is, for one that is not over one recording (the comparison):
--       build.work(step, pause, own)   the work, -> the result or nil and why; `step` once per small unit, pause()
--                                      after a larger one, pause(seconds) gives way at once, `own` waits for a
--                                      frame for the result
--       build.hold()                   may be nil: true while the job must wait (it asks again every half second)
--       build.check()                  may be nil: asked in every new frame, why the job no longer matters
--       build.done(result, why, text)  as above
--       build.options                  may be nil: the options of the job, when it is not one the player asked for
--   Work.Later(fn)         fn alone in a coming frame, before every build and in a fight too: for what costs a large part of
--                          a frame and is not cut (a page drawn again, cards made ahead). -> the handle
--   Work.Sort(list, less, step)   table.sort for a list that can be long: -> the list in order (maybe a new table)
--   Work.Spent()           ms (nil without a clock) and frames of the build that runs, until now: for compute and done
--
-- The limit is time, the library's: 4 ms a frame, 1 ms in a fight, where a build goes on more slowly. So the units must be
-- small: `step` looks at the clock every STEPS calls, and nothing between two looks costs over 150 000 instructions
-- (Tests/long/test_timeline_budget.lua). A recording of at most Report.AT_ONCE rows and events is done in the caller's
-- frame when there is room, and its `done` is called outside the job, so a build it asks for can run there too. For a
-- larger one nothing is done there, and the result comes in a frame where the addon did no other long work, free for
-- what shows it.
-- No job has a key: with one, a second request would take the place of the first, whose `done` would never be called.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local Work = {}
ns.Work, ns.modules.Work = Work, Work

local Compat = ns.Compat
local sort = table.sort
local STEPS = 100
local SORT = 800
local HELD = 0.5      -- seconds a job that holds itself waits before it asks again
local OPTIONS = { combat = true }
Work.FIRST = { combat = true, priority = 1 }     -- before the builds

local jobs
local current      -- the build that runs, or ran last
local worked       -- Compat.Now() of the last frame that had a slice of ours

-- `done` may raise: that is the client's handler's, and the build is over all the same.
local function answer(build, result, why, text)
	build.over = true
	xpcall(function() build.done(result, why, text) end, Compat.ReportError)
end

local function failed(err)
	local build, Diag = current, ns.Diagnostics
	if build and not build.over then answer(build, nil, "error", Diag and Diag.CleanError(err) or tostring(err)) end
end

local function measured(ms, _, fn)
	worked = Compat.Now()
	if current and current.run == fn then current.ms = current.ms + ms end
end

function Work.Jobs()
	if not jobs then
		local lib = LibStub and LibStub("AzerothLib-Jobs-1.0", true)
		jobs = lib and lib:New(ADDON_NAME, { quietErrors = true, onError = failed, onMeasure = measured })
	end
	return jobs
end

function Work.Spent()
	local now, since = Compat.ProfileMs(), current.since
	return now and since and current.ms + now - since or nil, current.frames
end

-- table.sort cannot give way: up to SORT entries (about 100 000 instructions) it does the work; a longer list is merged
-- two runs at a time, the parts that are in order already, until one is left. Equal entries then keep their order.
function Work.Sort(list, less, step)
	local n = #list
	if n <= SORT then
		sort(list, less)
		return list
	end
	local function runEnd(from)
		repeat
			from = from + 1
			step()
		until from > n or less(list[from], list[from - 1])
		return from
	end
	while true do
		local out, first = {}, 1
		while first <= n do
			local middle = runEnd(first)
			if middle > n and first == 1 then return list end
			local last = middle <= n and runEnd(middle) or middle
			local i, j = first, middle
			for k = first, last - 1 do
				if j >= last or i < middle and not less(list[j], list[i]) then
					out[k], i = list[i], i + 1
				else
					out[k], j = list[j], j + 1
				end
				step()
			end
			first = last
		end
		list = out
	end
end

local function noop() end

function Work.Run(build)
	local handle, whole

	local function begin()      -- a slice begins
		current, build.frame = build, Compat.Now()
		build.since, build.frames = Compat.ProfileMs(), build.frames + 1
	end
	local function run(yield)
		local function held()       -- waits while the job holds itself
			while not whole and build.hold and build.hold() do yield(HELD) end
		end
		local function pause(seconds)
			yield(seconds)
			if Compat.Now() == build.frame then return end
			held()
			begin()
			local why = build.check and build.check()
			if why then
				answer(build, nil, why)
				handle:Cancel()
				yield(0)            -- and does not come back
			end
		end
		local count = 0
		local function step()
			count = count + 1
			if count == STEPS then
				count = 0
				pause()
			end
		end
		local function own()        -- waits for a frame where the addon has done no other long work
			repeat pause(0) until worked ~= build.frame
		end
		current = build
		held()
		begin()
		local result, why = build.work(step, pause, own)
		-- done in the caller's frame: answered outside the job, so that a build `done` asks for can run at once too
		if result and build.asking then
			build.result = result
		else
			answer(build, result, why)
		end
	end
	build.run = run
	build.ms, build.frames, build.asking = 0, 0, true
	handle = Work.Jobs() and jobs:Run(run, nil, build.options or OPTIONS)
	build.asking = false
	if build.result then
		build.since = Compat.ProfileMs()      -- the library has measured the slice: it counts once
		answer(build, build.result)
	elseif not handle then              -- a client without frames: now, whole
		worked, whole = nil, true
		local ok, err = pcall(run, noop)
		if not ok then failed(err) end
	end
	return handle
end

function Work.Later(fn)
	return Work.Run{ options = Work.FIRST, done = fn, work = function(_, _, own)
		own()
		return true
	end }
end

function Work.Build(id, build)
	local Storage = ns.Storage
	local s = Storage.Get(id)
	if not s then build.done(nil, "unknown") return end
	if s.state == "open" or (ns.Recorder and ns.Recorder.current == s) then build.done(nil, "recording") return end

	function build.check()      -- deleted or turned off meanwhile
		return Storage.Get(id) ~= s and "unknown" or not build.on() and "off"
	end
	function build.work(step, pause, own)
		local large = (s.n or 0) + (s.ne or 0) > ns.Report.AT_ONCE
		if large then pause(0) end
		local d, why = Storage.Decode(id, pause)
		local result = d and build.compute(s, d, step, pause)
		if result and large then own() end
		return result, why
	end
	return Work.Run(build)
end

if ns.addon then ns.addon.Work = Work end
