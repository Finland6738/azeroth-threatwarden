-- What the fixtures of v1.1.0 are made of (M26, docs/roadmap/M26-azeroth-lib.md "The saved data"). Shared by the
-- script that records them on the code of the tag (tools/make_fixtures.py, Tests/fixtures/v1_1_0/record.lua) and by
-- the test that compares the addon of today with them (Tests/test_fixtures_v1_1_0.lua): both load the saved data in a
-- fresh client and ask for the same results in the same order. Loaded inside a test, in the environment of the test file.
-- Both files boot the client as shipped, so the recordings hold what a player's would.
local C = {}

C.DIR = "Tests/fixtures/v1_1_0/"

-- A value as a table literal, keys sorted: one entry per line, so that a difference names a line; a table without
-- tables in it on one line, which keeps the files small.
local function serialize(value, out, indent)
	local t = type(value)
	if t == "number" then
		out[#out + 1] = string.format("%.14g", value)
	elseif t == "string" then
		out[#out + 1] = string.format("%q", value)
	elseif t == "boolean" then
		out[#out + 1] = tostring(value)
	elseif t == "table" then
		local keys, flat = {}, true
		for k, v in pairs(value) do
			-- functions are not results; the "session" of a model is the recording, compared in the saved text
			if type(v) ~= "function" and k ~= "session" then
				keys[#keys + 1] = k
				if type(v) == "table" then flat = false end
			end
		end
		table.sort(keys, function(a, b)
			if type(a) ~= type(b) then return type(a) < type(b) end
			if type(a) == "boolean" then return b and not a end
			return a < b
		end)
		out[#out + 1] = flat and "{" or "{\n"
		for i, k in ipairs(keys) do
			if not flat then out[#out + 1] = indent .. " " elseif i > 1 then out[#out + 1] = "," end
			out[#out + 1] = (type(k) == "string" and k or "[" .. tostring(k) .. "]") .. "="
			serialize(value[k], out, indent .. " ")
			if not flat then out[#out + 1] = "\n" end
		end
		out[#out + 1] = flat and "}" or indent .. "}"
	else
		error("a fixture cannot hold a " .. t)
	end
end

function C.Text(value)
	local out = {}
	serialize(value, out, "")
	out[#out + 1] = "\n"
	return table.concat(out)
end

-- Runs a build that answers through `done`, advancing the client's clock until it does.
local function await(start)
	local answered, first, second
	start(function(a, b) answered, first, second = true, a, b end)
	for _ = 1, 2000 do
		if answered then return first, second end
		Mock.Advance(0.02, 0.02)
	end
	fail("a build never answered")
end

local function build(what, start)
	local result, why = await(start)
	if not result then fail(what .. ": " .. tostring(why)) end
	return result
end

local function export(request)
	return build("export " .. request.kind .. " " .. request.format,
		function(done) Mock.ns.Export.Build(request, done) end)
end

-- The saved text of a variable as a value.
local function read(text)
	local chunk = assert(loadstring("return " .. text))
	setfenv(chunk, {})
	return chunk()
end

-- A fresh client with the saved texts `saved` = { account = , char = } on disk.
function C.Load(saved)
	T.boot(function(M)
		M.saved = { AzerothThreatwardenDB = read(saved.account), AzerothThreatwardenCharDB = read(saved.char) }
	end)
	Mock.Advance(1)
end

-- The saved texts after a logout of the client as it is.
function C.Logout()
	Mock.Reload()
	Mock.Advance(1)
	return { account = Mock.savedText.AzerothThreatwardenDB, char = Mock.savedText.AzerothThreatwardenCharDB }
end

-- { name, text } of every result of the loaded recordings, in the order they are stored.
function C.Results()
	local ns, out = Mock.ns, {}
	local function add(name, text) out[#out + 1] = { name = name, text = text } end
	local ids = {}
	for _, s in ipairs(AzerothThreatwardenDB.sessions) do ids[#ids + 1] = s.id end
	for i, id in ipairs(ids) do
		local head = "fight" .. i .. "_"
		add(head .. "report", C.Text(build("report", function(done) ns.Report.Build(id, done) end)))
		add(head .. "timeline", C.Text(build("timeline", function(done) ns.Timeline.Build(id, done) end)))
		add(head .. "metrics", C.Text(build("metrics", function(done) ns.Metrics.Build(id, done) end)))
		for _, kind in ipairs({ "fight", "events", "readings" }) do
			add(head .. "export_" .. kind, C.Text(export{ kind = kind, format = "csv", id = id }))
		end
		add(head .. "export_text", C.Text(export{ kind = "fight", format = "text", id = id }))
	end
	-- the three fights are of the same enemy, in two kinds of group and two roles: no filter leaves one out
	local all = { group = false, diff = false, role = false }
	local comparison = build("comparison", function(done) ns.Compare.Build("npc:448", all, nil, done) end)
	add("comparison", C.Text(comparison))
	for _, format in ipairs({ "csv", "text" }) do
		add("comparison_export_" .. format, C.Text(export{ kind = "compare", format = format, result = comparison }))
	end
	return out
end

-- Recordings at the limits of one session (30 000 rows, about 6 000 events), made with the functions of Data/Session.lua:
-- name -> what it adds at each tick. Their timelines are megabytes of text, so limits.txt holds a number for each part.
C.LIMITS = {
	-- a raid of 40 read at every tick: states, crossings, holders, alerts, deaths
	{ name = "raid", units = 40, ticks = 750, tick = function(S, s, i, t)
		for u = 1, 40 do
			local p = u == 2 and 1000 or (i * 7 + u * 13) % 1100
			S.AddRow(s, t, 1, u, p, p >= 1000 and "3" or "0")
		end
		for u = 3, 9 do
			S.AddEvent(s, t, "S", 1, u, 0, ("SWDU"):sub((i + u) % 4 + 1, (i + u) % 4 + 1),
				("SWDU"):sub((i + u + 3) % 4 + 1, (i + u + 3) % 4 + 1))
		end
		if i % 20 == 0 then S.AddEvent(s, t, "A", 1, 1 + i % 3, 2, "0", "1") end
		if i % 9 == 0 then S.AddEvent(s, t, "L", 1, 5, 3, "w", "1", "0") end
		if i % 50 == 0 then S.AddEvent(s, t, "D", 0, 1 + i % 40) end
	end },
	-- nothing readable, and every tick something that breaks a segment or makes a gap of the whole chart
	{ name = "gaps", units = 40, ticks = 750, tick = function(S, s, i, t)
		local what, mob = i % 5, 1 + i % 5
		if what == 0 then S.AddEvent(s, t, "T", 0, 0, 0, i % 2 == 0 and "d" or "l")
		else S.AddEvent(s, t, "T", mob) end
		S.AddEvent(s, t, "M", 0, 0, 0, ("vns"):sub(i % 3 + 1, i % 3 + 1), "S")
		if i % 7 == 0 then S.AddEvent(s, t, "G", 0, 0, 0, "t", "-", "-", 12) end
		if i % 11 == 0 then
			S.AddEvent(s, t, "c")
			S.AddEvent(s, t + 1, "C", 0, 0, 0, "2")
		end
		for u = 1, 4 do S.AddEvent(s, t + 1, "S", mob, u, 0, u % 2 == 0 and "U" or "-", "S") end
		for u = 1, 40 do
			local code = ("S0MaT"):sub((i + u) % 5 + 1, (i + u) % 5 + 1)
			S.AddRow(s, t + 1, mob, u, code == "0" and 500 + u or -1, code)
		end
	end },
	-- one unit alone, at 10 readings a second, unknown two times in three
	{ name = "alone", units = 1, ticks = 30000, step = 1, tick = function(S, s, i, t)
		S.AddRow(s, t, 1, 1, i % 3 == 0 and i % 900 or -1, i % 3 == 0 and "0" or "S")
		if i % 6 == 0 then S.AddEvent(s, t, "S", 1, 1, 0, i % 12 == 0 and "U" or "W", i % 12 == 0 and "W" or "U") end
	end },
}

local function limitSession(case)
	local S = Mock.ns.Session
	local s = S.New{ id = "limits-" .. case.name, started = 100000, group = "raid",
		rec = { hz = 2, warning = 80, danger = 95, mode = "values" } }
	for u = 1, case.units do
		S.AddUnit(s, { name = "Raider" .. u, token = "raid" .. u, me = u == 1 or nil, role = u == 2 and "TANK" or nil }, 0)
	end
	for m = 1, 5 do S.AddMob(s, { name = "Boss" .. m }, 0) end
	S.AddEvent(s, 0, "C", 0, 0, 0, "1")
	S.AddEvent(s, 0, "M", 0, 0, 0, "v")
	S.AddEvent(s, 0, "T", 1)
	local step = case.step or 5
	for i = 1, case.ticks do case.tick(S, s, i, i * step) end
	S.AddEvent(s, case.ticks * step + 5, "c")
	S.Join(s)
	s.state, s.ended, s.dur, s.fight = "complete", "combat", case.ticks * step + 5, case.ticks * step + 5
	eq(s.n, S.LIMITS.rows, case.name)
	return s
end

-- One line for each part of `value`: its name and a number made of all its text.
local function digest(value)
	local keys, out = {}, {}
	for k, v in pairs(value) do
		if type(v) ~= "function" and k ~= "session" then keys[#keys + 1] = k end
	end
	table.sort(keys)
	for i, k in ipairs(keys) do
		local text, sum = C.Text(value[k]), 0
		for at = 1, #text do sum = (sum * 65599 + text:byte(at)) % 4294967296 end
		out[i] = ("%s %.0f %d"):format(k, sum, #text)
	end
	return table.concat(out, "\n")
end

-- The recording at the limits number `i` (of `list`, by default C.LIMITS), stored in the client as it is.
function C.AddLimit(i, list)
	local ns = Mock.ns
	truthy(ns.Config:Set("account.settings.recording.maxKB", ns.Config.RECORDING.maxKB.max))
	local s = limitSession((list or C.LIMITS)[i])
	truthy(ns.Storage.Add(s))
	return s
end

-- The timeline of each, as text: today's addon gives the same as v1.1.0.
function C.Limits()
	local out = {}
	for i, case in ipairs(C.LIMITS) do
		local s = C.AddLimit(i)
		local model = build("timeline", function(done) Mock.ns.Timeline.Build(s.id, done) end)
		out[#out + 1] = ("[%s] %d rows, %d events\n%s\n"):format(case.name, model.rows, model.ne, digest(model))
		truthy(Mock.ns.Storage.Delete(s.id))
	end
	return table.concat(out)
end

---------------------------------------------------------------------------------------------------------------------
-- The reports with their parts on and off (M26.5): the *Aggro lost* card and the role signals
---------------------------------------------------------------------------------------------------------------------
C.PARTS = {
	{ name = "all", off = {} },
	{ name = "no-aggrolost", off = { "aggroLost" } },
	{ name = "no-signals", off = { "signals" } },
	{ name = "neither", off = { "aggroLost", "signals" } },
}

-- The recordings at the limits, one with an aggro loss every 2 s (188 of them) as Tests/long/test_frame_budget.lua
-- makes it, and one full of percentage drops: the same unit holds the mob all along (a drop is counted only when the
-- holder has held for 3 s).
C.REPORT_LIMITS = { C.LIMITS[1], C.LIMITS[2], C.LIMITS[3],
	{ name = "losses", units = 40, ticks = 750, tick = function(S, s, i, t)
		for u = 1, 40 do
			local p = u == 2 and 1000 or (i * 7 + u * 13) % 1100
			S.AddRow(s, t, 1, u, p, p >= 1000 and "3" or "0")
		end
		for u = 3, 12 do
			local now = (i + u) % 4 == 0 and "W" or ((i + u) % 11 == 0 and "D" or "S")
			if i % 3 == 0 and s.ne < 5900 then S.AddEvent(s, t, "S", 1, u, 0, now, "S") end
		end
		if s.ne < 5950 then
			if i % 4 == 1 then S.AddEvent(s, t, "A", 1, 3 + i % 38, 2, "0", "1")
			elseif i % 4 == 3 then S.AddEvent(s, t, "A", 1, 2, 3 + (i - 2) % 38, "1", "0") end
		end
	end },
	{ name = "drops", units = 40, ticks = 750, tick = function(S, s, i, t)
		if i == 1 then S.AddEvent(s, t, "A", 1, 2, 0, "0", "1") end
		for u = 1, 40 do
			local p = u == 2 and 1000 or (i * 70 + u * 130) % 990
			S.AddRow(s, t, 1, u, p, u == 2 and "3" or "0")
		end
	end } }

local function turnOff(part)
	for _, id in ipairs(part.off) do
		truthy(Mock.ns.Config:Set("account.settings.features." .. id, false), id)
	end
	Mock.Advance(1)
end

local function report(id)
	return build("report", function(done) Mock.ns.Report.Build(id, done) end)
end

-- The reports of the three saved fights with a part off, one digest of each part of the report. (With every part on
-- they are the files fight1_report.txt and its two sisters.)
function C.ReportParts(saved)
	local out = {}
	for _, part in ipairs(C.PARTS) do
		if #part.off > 0 then
			C.Load(saved)
			turnOff(part)
			local ids = {}
			for _, s in ipairs(AzerothThreatwardenDB.sessions) do ids[#ids + 1] = s.id end
			for i, id in ipairs(ids) do
				out[#out + 1] = ("[fight%d %s]\n%s\n"):format(i, part.name, digest(report(id)))
			end
		end
	end
	return table.concat(out)
end

-- The report of each recording at the limits with each choice of parts: one digest of each part of the report, and
-- how many losses and drops it holds. `note` (may be nil) is called after each recording is stored.
function C.LimitReports(saved)
	local out = {}
	for i = 1, #C.REPORT_LIMITS do
		for _, part in ipairs(C.PARTS) do
			C.Load(saved)
			turnOff(part)
			local s = C.AddLimit(i, C.REPORT_LIMITS)
			local r = report(s.id)
			local losses = r.rows.aggroLosses.value
			out[#out + 1] = ("[%s %s] %s losses, %s drops\n%s\n"):format(C.REPORT_LIMITS[i].name, part.name,
				tostring(losses and #losses), tostring(r.drops and r.drops.value), digest(r))
		end
	end
	return table.concat(out)
end

---------------------------------------------------------------------------------------------------------------------
-- The metrics at the limits and a comparison of twenty fights (M26.6)
---------------------------------------------------------------------------------------------------------------------
-- The metrics of each recording of C.REPORT_LIMITS, with the *Aggro lost* card (which adds a metric) on and off.
function C.LimitMetrics(saved)
	local out = {}
	for i = 1, #C.REPORT_LIMITS do
		for _, part in ipairs({ C.PARTS[1], C.PARTS[2] }) do
			C.Load(saved)
			turnOff(part)
			local s = C.AddLimit(i, C.REPORT_LIMITS)
			local m = build("metrics", function(done) Mock.ns.Metrics.Build(s.id, done) end)
			out[#out + 1] = ("[%s %s]\n%s\n"):format(C.REPORT_LIMITS[i].name, part.name, digest(m))
		end
	end
	return table.concat(out)
end

C.FIGHTS = 20

-- Fight `k` of twenty of the same enemy at the row limit: 40 units for 750 recording ticks, stored with its summary.
function C.AddFight(k)
	local ns = Mock.ns
	local S = ns.Session
	local s = S.New{ id = "compare-" .. k, started = 4000 + k, group = "raid", diff = 3,
		rec = { hz = 2, warning = 80, danger = 95, mode = "values" } }
	for u = 1, 40 do
		S.AddUnit(s, { name = "Raider" .. u, token = "raid" .. u, me = u == 1 or nil,
			role = u <= 2 and "TANK" or "DAMAGER" }, 0)
	end
	S.AddMob(s, { name = "Boss", class = "worldboss", npc = 9001 }, 0)
	S.AddEvent(s, 0, "C", 0, 0, 0, "1")
	S.AddEvent(s, 0, "M", 0, 0, 0, "v")
	S.AddEvent(s, 0, "T", 1)
	S.AddEvent(s, 0, "A", 1, 2, 0, "1")
	for u = 1, 40 do S.AddEvent(s, 0, "S", 1, u, 0, "S", "-") end
	for tick = 1, 750 do
		local t = tick * 5
		for u = 1, 40 do
			local p = u == 2 and 1000 or ((tick * 7 + u * 13 + k) % 1100)
			S.AddRow(s, t, 1, u, p, p >= 1000 and "3" or "0")
		end
		if tick % 50 == 0 then
			local u = 3 + tick % 30
			S.AddEvent(s, t, "S", 1, u, 0, "W", "S")
			S.AddEvent(s, t + 1, "S", 1, u, 0, "S", "W")
		end
	end
	for u = 1, 40 do s.q.v[u] = 750 end
	S.AddEvent(s, 3755, "c")
	S.Join(s)
	s.state, s.ended, s.dur, s.fight = "complete", "combat", 3755, 3755
	eq(s.n, S.LIMITS.rows)
	truthy(ns.Storage.Add(s))
	truthy(ns.Storage.Closed(s, true))
	for _ = 1, 100 do Mock.Advance(0.02, 0.02) end      -- its summary
	return s
end

-- The comparison of those twenty, one digest of each part.
function C.Comparison(saved)
	C.Load(saved)
	truthy(Mock.ns.Config:Set("account.settings.recording.maxKB", Mock.ns.Config.RECORDING.maxKB.max))
	for k = 1, C.FIGHTS do C.AddFight(k) end
	local result = build("comparison", function(done) Mock.ns.Compare.Build("npc:9001", nil, nil, done) end)
	eq(result.counted, C.FIGHTS)
	return digest(result) .. "\n"
end

---------------------------------------------------------------------------------------------------------------------
-- The exports at the limits (M26.7)
---------------------------------------------------------------------------------------------------------------------
C.EXPORTS = { { "fight", "csv" }, { "fight", "text" }, { "events", "csv" }, { "readings", "csv" } }

-- Every export of each recording of C.REPORT_LIMITS, with the names and without, one digest of each text.
function C.LimitExports(saved)
	local out = {}
	for i = 1, #C.REPORT_LIMITS do
		C.Load(saved)
		local s = C.AddLimit(i, C.REPORT_LIMITS)
		for _, replace in ipairs({ false, true }) do
			local texts = {}
			for _, e in ipairs(C.EXPORTS) do
				texts[e[1] .. "_" .. e[2]] = export{ kind = e[1], format = e[2], id = s.id, replace = replace }
			end
			out[#out + 1] = ("[%s names %s]\n%s\n"):format(C.REPORT_LIMITS[i].name, replace and "replaced" or "kept",
				digest(texts))
		end
	end
	return table.concat(out)
end

-- *Reset settings* as the button of the Settings window does it (UI/Settings.lua).
function C.ResetSettings()
	local ns = Mock.ns
	if ns.Profiles and ns.Profiles.enabled then return ns.Profiles.ResetSettings() end
	return ns.Config:ResetSettings()
end

return C
