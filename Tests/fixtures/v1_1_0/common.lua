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

-- *Reset settings* as the button of the Settings window does it (UI/Settings.lua).
function C.ResetSettings()
	local ns = Mock.ns
	if ns.Profiles and ns.Profiles.enabled then return ns.Profiles.ResetSettings() end
	return ns.Config:ResetSettings()
end

return C
