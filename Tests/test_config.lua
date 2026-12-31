-- Core/Config.lua (SPEC-02 §3, DAT-20–DAT-25; ADR 0005): defaults, rules, wrong values back to their defaults, the
-- migrations from hand-written older data, read-only on a newer schema, damaged tables under `corrupt`, Set and
-- CONFIG_CHANGED, the resets, the saved-data lines of /atw debug, and the survival across /reload and logout.
-- Adapted from Azeroth Accord (Tests/test_config.lua), same owner, GPL-3.0 (ADR 0012).
-- Saved data is written in before_boot / boot setups (Mock.saved): the harness serializes it and restores it before
-- ADDON_LOADED, like the client. Mock.OnFilesLoaded changes Config (a later schema, a migration) before ADDON_LOADED.

local function C() return Mock.ns.Config end
local function issues() return table.concat(C().issues, "\n") end
local function report() return Mock.ns.Diagnostics.Report() end

-- Records the CONFIG_CHANGED paths from now on.
local function changes()
	local seen = {}
	Mock.ns.Bus.On("CONFIG_CHANGED", function(path) seen[#seen + 1] = path end)
	return seen
end

-- The profiles (M8) write the live settings at login; their own groups and test_profiles.lua switch them on.
before_boot(function(M) M.features = { profiles = false } end)

describe("defaults (SPEC-02 §3.2, §3.3)", function()
	it("creates both variables, account schema 9 and character schema 3, with every default, with no problem", function()
		eq(AzerothThreatwardenDB.schema, 9)
		eq(AzerothThreatwardenCharDB.schema, 3)
		deepEq(AzerothThreatwardenDB.settings, { language = "auto", theme = "nebula", effects = true, animations = true,
			font = "addon", minimap = { hide = false, minimapPos = 200 },
			monitor = Mock.ns.Config.MONITOR_DEFAULTS, alerts = Mock.ns.Config.ALERTS_DEFAULTS,
			coach = Mock.ns.Config.COACH_DEFAULTS, recording = Mock.ns.Config.RECORDING_DEFAULTS,
			mobs = Mock.ns.Config.MOBS_DEFAULTS, heatmap = Mock.ns.Config.HEATMAP_DEFAULTS, palette = "standard",
			marks = "both", activeColour = "theme", view = Mock.ns.Config.VIEW_DEFAULTS, signals = Mock.ns.Config.SIGNALS_DEFAULTS,
			advice = Mock.ns.Config.ADVICE_DEFAULTS, tactics = Mock.ns.Config.TACTICS_DEFAULTS, plates = Mock.ns.Config.PLATES_DEFAULTS,
			vigil = Mock.ns.Config.VIGIL_DEFAULTS, announce = Mock.ns.Config.ANNOUNCE_DEFAULTS,
			features = Mock.ns.Config.FEATURE_DEFAULTS })
		deepEq(AzerothThreatwardenDB.corrupt, {})
		deepEq(AzerothThreatwardenCharDB.ui, { shown = true, locked = false, scale = 1.0, size = {}, autoHeight = true,
			maxRows = 10, lastTab = "monitor", lastPage = "settings", replay = { speed = 1 },
			mobs = { window = false, shown = false, autoHeight = true }, settings = {}, vigil = { pool = {} } })
		isNil(C():Get("char.ui.pos"), "the window starts at the centre")
		eq(#C().issues, 0)
		falsy(C():IsReadOnly())
		eq(C().found.account, "none")
		eq(C().db.account, AzerothThreatwardenDB, "the addon works on the saved table itself")
		eq(AzerothThreatwarden.Config, C())
		eq(C().DEV, true, "a checkout is a development build (the packager turns it off)")
	end)

	it("has the enumerations of the specification", function()
		eq(C().LANGUAGES[1], "auto")
		eq(C().LANGUAGES[2], "enUS")
		contains(C().LANGUAGES, "itIT")
		deepEq(C().THEMES, { "nebula", "aurora", "warden" })
		deepEq(C().FONT_SOURCES, { "addon", "game" })
		deepEq(C().TABS, { "monitor", "settings", "reports" })
		deepEq(C().PAGES, { "settings", "features", "legend", "about" })
		eq(#C().POINTS, 9)
		eq(C().MAX_CORRUPT, 5)
	end)

	it("emits CONFIG_LOADED once at ADDON_LOADED, and no CONFIG_CHANGED", function()
		local seen = {}
		boot(function(M)
			M.OnFilesLoaded(function()
				M.ns.Bus.On("CONFIG_LOADED", function() seen[#seen + 1] = "loaded" end)
				M.ns.Bus.On("CONFIG_CHANGED", function(path) seen[#seen + 1] = path end)
			end)
		end)
		deepEq(seen, { "loaded" })
	end)
end)

describe("existing data", function()
	before_boot(function(M)
		M.features = { recording = false }   -- Storage would set the unknown session aside (test_storage.lua)
		M.saved = {
			AzerothThreatwardenDB = { schema = 1, settings = { theme = "aurora", minimap = { lock = true } },
				sessions = { { kept = true } } },
			AzerothThreatwardenCharDB = { schema = 1, ui = { scale = 1.5, unknown = "x",
				pos = { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 12.5, y = -3 } } },
		}
	end)

	it("gets what is missing and keeps every value, known or not (DAT-25)", function()
		eq(C():Get("account.settings.theme"), "aurora")
		eq(C():Get("account.settings.language"), "auto")
		eq(AzerothThreatwardenDB.settings.minimap.lock, true, "a key LibDBIcon adds stays")
		eq(AzerothThreatwardenDB.settings.minimap.minimapPos, 200)
		deepEq(AzerothThreatwardenDB.sessions, { { kept = true } }, "an unknown key stays")
		eq(C():Get("char.ui.scale"), 1.5)
		eq(AzerothThreatwardenCharDB.ui.unknown, "x")
		deepEq(C():Get("char.ui.pos"), { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 12.5, y = -3 })
		eq(C().found.account, 1)
		eq(#C().issues, 0)
	end)
end)

describe("wrong values (DAT-22)", function()
	before_boot(function(M)
		M.saved = {
			AzerothThreatwardenDB = { schema = 1, settings = { language = "xxXX", theme = 3, effects = "yes",
				font = "serif", minimap = { hide = 1, minimapPos = 400 } } },
			AzerothThreatwardenCharDB = { schema = 1, ui = { shown = "no", locked = 0, scale = 7, lastTab = "timeline",
				lastPage = "x", pos = { point = "MIDDLE", relativePoint = "CENTER", x = 1, y = 2 },
				size = { compact = { w = 10, h = 5000 }, wide = { w = "a", h = 1 } } } },
		}
	end)

	it("go back to their defaults without a Lua error", function()
		eq(#Mock.errors, 0)
		deepEq(AzerothThreatwardenDB.settings, { language = "auto", theme = "nebula", effects = true, animations = true,
			font = "addon", minimap = { hide = false, minimapPos = 200 },
			monitor = Mock.ns.Config.MONITOR_DEFAULTS, alerts = Mock.ns.Config.ALERTS_DEFAULTS,
			coach = Mock.ns.Config.COACH_DEFAULTS, recording = Mock.ns.Config.RECORDING_DEFAULTS,
			mobs = Mock.ns.Config.MOBS_DEFAULTS, heatmap = Mock.ns.Config.HEATMAP_DEFAULTS, palette = "standard",
			marks = "both", activeColour = "theme", view = Mock.ns.Config.VIEW_DEFAULTS, signals = Mock.ns.Config.SIGNALS_DEFAULTS,
			advice = Mock.ns.Config.ADVICE_DEFAULTS, tactics = Mock.ns.Config.TACTICS_DEFAULTS, plates = Mock.ns.Config.PLATES_DEFAULTS,
			vigil = Mock.ns.Config.VIGIL_DEFAULTS, announce = Mock.ns.Config.ANNOUNCE_DEFAULTS,
			features = Mock.ns.Config.FEATURE_DEFAULTS })
		local ui = AzerothThreatwardenCharDB.ui
		eq(ui.shown, true)
		eq(ui.locked, false)
		eq(ui.scale, 1.0)
		eq(ui.lastTab, "monitor", "timeline is not a tab before M5")
		eq(ui.lastPage, "settings")
		isNil(ui.pos)
		isNil(ui.size.wide)
		falsy(C():IsReadOnly())
	end)

	it("bring a size back within the limits of its layout instead of resetting it", function()
		deepEq(AzerothThreatwardenCharDB.ui.size.compact, { w = 220, h = 800 })
	end)

	it("are listed by path, without the values", function()
		local text = issues()
		for _, path in ipairs({ "account.settings.language", "account.settings.theme", "account.settings.effects",
			"account.settings.font", "account.settings.minimap.hide", "account.settings.minimap.minimapPos",
			"char.ui.shown", "char.ui.locked", "char.ui.scale", "char.ui.lastTab", "char.ui.lastPage", "char.ui.pos",
			"char.ui.size.wide" }) do
			contains(text, path .. ": reset (", path)
		end
		contains(text, "char.ui.size.compact: brought within the limits")
		contains(text, "account.settings.minimap.minimapPos: reset (above 360)")
		falsy(text:find("xxXX", 1, true))
	end)

	it("of a table set the table aside in `corrupt`; plain values are only reset", function()
		local corrupt = AzerothThreatwardenDB.corrupt
		eq(#corrupt, 2)
		eq(corrupt[1].scope, "char")
		eq(corrupt[1].path, "char.ui.pos")
		eq(corrupt[1].kind, "table")
		eq(corrupt[1].at, GetServerTime())
		deepEq(corrupt[1].data, { point = "MIDDLE", relativePoint = "CENTER", x = 1, y = 2 })
		eq(corrupt[2].path, "char.ui.size.wide")
	end)

	it("are fixed once: the next load finds nothing", function()
		Mock.Reload()
		eq(#C().issues, 0)
		eq(#AzerothThreatwardenDB.corrupt, 2)
	end)
end)

describe("numbers the file cannot hold, written by the addon itself", function()
	it("are reset too: not a finite number, a scale off its step", function()
		boot(function(M)
			M.OnFilesLoaded(function()
				AzerothThreatwardenDB = { schema = 1, settings = { minimap = { minimapPos = 0 / 0 } } }
				AzerothThreatwardenCharDB = { schema = 1, ui = { scale = 1.23, size = { wide = { w = math.huge, h = 500 } } } }
			end)
		end)
		eq(AzerothThreatwardenDB.settings.minimap.minimapPos, 200)
		near(AzerothThreatwardenCharDB.ui.scale, 1.25, 1e-9)
		isNil(AzerothThreatwardenCharDB.ui.size.wide)
		contains(issues(), "minimapPos: reset (not a finite number)")
		contains(issues(), "char.ui.scale: rounded to 0.05")
		Mock.Reload()   -- and the file can be written
		eq(#C().issues, 0)
	end)
end)

describe("Set and Get (SPEC-02 §3.4)", function()
	it("store a valid value and emit CONFIG_CHANGED(path) only when it changes", function()
		local seen = changes()
		truthy(C():Set("account.settings.theme", "warden"))
		truthy(C():Set("account.settings.theme", "warden"))
		truthy(C():Set("char.ui.locked", true))
		truthy(C():Set("account.settings.minimap.hide", true))
		deepEq(seen, { "account.settings.theme", "char.ui.locked", "account.settings.minimap.hide" })
		eq(AzerothThreatwardenDB.settings.theme, "warden")
		eq(C():Get("char.ui.locked"), true)
	end)

	it("refuse a wrong value with the reason, and keep the old one", function()
		local seen = changes()
		local cases = {
			{ "account.settings.language", "xxXX", "not an allowed value" },
			{ "account.settings.effects", "no", "expected boolean, got string" },
			{ "account.settings.minimap.minimapPos", -1, "below 0" },
			{ "char.ui.scale", 3, "above 2" },
			{ "char.ui.scale", 0 / 0, "not a finite number" },
			{ "char.ui.lastTab", "timeline", "not an allowed value" },
			{ "char.ui.pos", { point = "TOP", relativePoint = "TOP", x = math.huge, y = 0 }, "bad shape" },
			{ "char.ui.size.compact", { w = 300 }, "bad shape" },
			{ "char.ui.shown", nil, "missing" },
		}
		for _, case in ipairs(cases) do
			local ok, why = C():Set(case[1], case[2])
			falsy(ok, case[1])
			eq(why, case[3], case[1])
		end
		eq(C():Get("account.settings.language"), "auto")
		eq(C():Get("char.ui.scale"), 1.0)
		deepEq(seen, {})
	end)

	it("refuse an unknown path and a whole container", function()
		eq(select(2, C():Set("account.nothing", 1)), "unknown path")
		eq(select(2, C():Set("account.schema", 2)), "unknown path")
		eq(select(2, C():Set("other.ui.scale", 1)), "unknown path")
		eq(select(2, C():Set("account.settings", {})), "not a value")
		eq(select(2, C():Set("account.corrupt", {})), "not a value")
		eq(select(2, C():Set("char.ui", {})), "not a value")
	end)

	it("round the scale, bring a size within its limits and accept nil for an optional value", function()
		truthy(C():Set("char.ui.scale", 1.32))
		near(C():Get("char.ui.scale"), 1.3, 1e-9)
		truthy(C():Set("char.ui.size.wide", { w = 2000, h = 100 }))
		deepEq(C():Get("char.ui.size.wide"), { w = 900, h = 420 })
		local pos = { point = "TOP", relativePoint = "BOTTOM", x = 1, y = 2 }
		truthy(C():Set("char.ui.pos", pos))
		pos.x = 99
		eq(C():Get("char.ui.pos").x, 1, "Set keeps a copy")
		truthy(C():Set("char.ui.pos", nil))
		isNil(AzerothThreatwardenCharDB.ui.pos)
	end)

	it("Get answers nil for a path that does not exist", function()
		isNil(C():Get("account.settings.nothing.deeper"))
		isNil(C():Get("nowhere.at.all"))
	end)

	it("Get allocates nothing after the first call of a path, and follows the stored value (ARC-06)", function()
		eq(C():Get("account.settings.animations"), true)
		local grown = math.huge
		for _ = 1, 3 do   -- the smallest of three batches under 4 KB, as the other allocation tests
			collectgarbage("collect")
			collectgarbage("stop")
			local before = collectgarbage("count")
			for _ = 1, 1000 do C():Get("account.settings.animations") end
			grown = math.min(grown, collectgarbage("count") - before)
			collectgarbage("restart")
		end
		truthy(grown < 4, "grew by " .. grown .. " KB")
		truthy(C():Set("account.settings.animations", false))
		eq(C():Get("account.settings.animations"), false)
		eq(C().db.account.settings, C():Get("account.settings"), "a table is the live one")
	end)
end)

describe("damaged data (DAT-24)", function()
	it("a variable that is not a table becomes a new one; only its type goes into `corrupt`", function()
		boot(function(M) M.saved = { AzerothThreatwardenDB = "garbage", AzerothThreatwardenCharDB = 12 } end)
		eq(type(AzerothThreatwardenDB), "table")
		eq(AzerothThreatwardenCharDB.schema, 3)
		eq(AzerothThreatwardenDB.settings.language, "auto")
		local corrupt = AzerothThreatwardenDB.corrupt
		eq(#corrupt, 2)
		deepEq(corrupt[1], { scope = "account", path = "account", kind = "string", at = GetServerTime() })
		deepEq(corrupt[2], { scope = "char", path = "char", kind = "number", at = GetServerTime() })
		contains(issues(), "AzerothThreatwardenDB: not a table, replaced by the defaults")
		eq(C().found.char, "damaged")
		eq(#Mock.errors, 0)
	end)

	it("a table of the wrong type goes back to its default, and the addon goes on", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 1, settings = "x" },
				AzerothThreatwardenCharDB = { schema = 1, ui = { size = 4 } } }
		end)
		eq(C():Get("account.settings.theme"), "nebula")
		deepEq(AzerothThreatwardenCharDB.ui.size, {})
		eq(AzerothThreatwardenDB.corrupt[1].path, "account.settings")
		eq(AzerothThreatwardenDB.corrupt[1].kind, "string")
		eq(AzerothThreatwardenDB.corrupt[2].path, "char.ui.size")
		truthy(C():Set("account.settings.theme", "aurora"), "writes work")
	end)

	it("the copy in `corrupt` keeps 3 levels and 50 keys", function()
		local big = { point = "X", deep = { a = { b = { c = 1 } } } }
		for i = 1, 80 do big["k" .. i] = i end
		boot(function(M)
			M.saved = { AzerothThreatwardenCharDB = { schema = 1, ui = { pos = { deep = { a = { b = { c = 1 } } } },
				size = { wide = big } } } }
		end)
		deepEq(AzerothThreatwardenDB.corrupt[1].data, { deep = { a = { b = "<table>" } } }, "the fourth level is not copied")
		local data = AzerothThreatwardenDB.corrupt[2].data
		local count = 0
		local function walk(t) for _, v in pairs(t) do count = count + 1 if type(v) == "table" then walk(v) end end end
		walk(data)
		eq(count, 50)
	end)

	it("keeps at most 5 entries, the oldest goes first", function()
		local old = {}
		for i = 1, 4 do old[i] = { scope = "account", path = "old" .. i, at = i, kind = "table" } end
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 1, corrupt = old },
				AzerothThreatwardenCharDB = { schema = 1, ui = { pos = 1, size = "s" } } }
		end)
		local corrupt = AzerothThreatwardenDB.corrupt
		eq(#corrupt, 5)
		eq(corrupt[1].path, "old2")
		eq(corrupt[4].path, "char.ui.pos")
		eq(corrupt[5].path, "char.ui.size")
	end)

	it("a `corrupt` list too long is cut, a damaged one is emptied without an entry of its own", function()
		local many = {}
		for i = 1, 8 do many[i] = { path = "p" .. i } end
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 1, corrupt = many } } end)
		eq(#AzerothThreatwardenDB.corrupt, 5)
		eq(AzerothThreatwardenDB.corrupt[1].path, "p4")
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 1, corrupt = { a = 1, "x" } } } end)
		deepEq(AzerothThreatwardenDB.corrupt, {})
		contains(issues(), "account.corrupt: reset (bad shape)")
	end)

	it("a missing or damaged schema is 0: the data is migrated and kept", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { settings = { theme = "aurora" } },
				AzerothThreatwardenCharDB = { schema = "two", ui = { locked = true } } }
		end)
		eq(AzerothThreatwardenDB.schema, 9)
		eq(AzerothThreatwardenDB.settings.theme, "aurora")
		eq(AzerothThreatwardenCharDB.schema, 3)
		eq(AzerothThreatwardenCharDB.ui.locked, true)
		eq(C().found.account, "none")
		eq(C().found.char, "damaged")
		contains(issues(), "AzerothThreatwardenDB: schema missing, treated as 0")
		contains(issues(), "AzerothThreatwardenCharDB: damaged schema, treated as 0")
		falsy(C():IsReadOnly())
		for _, bad in ipairs({ -3, 1.5 }) do
			boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = bad } } end)
			eq(C().found.account, "damaged", tostring(bad))
			eq(AzerothThreatwardenDB.schema, 9)
		end
	end)
end)

describe("migrations (DAT-20)", function()
	it("have one step per version for both variables", function()
		for _, scope in ipairs({ "account", "char" }) do
			for n = 1, C().SCHEMAS[scope] do eq(type(C().migrations[scope][n]), "function", scope .. " " .. n) end
		end
	end)

	it("step 1 is idempotent on hand-written data of version 0", function()
		local data = { settings = { language = "itIT", minimap = { hide = true } }, extra = { 1, 2 } }
		local once = C().Copy(data)
		truthy(C().Migrate("account", once, 0, 1))
		local twice = C().Copy(once)
		C().migrations.account[1](twice)
		deepEq(twice, once)
		eq(once.schema, 1)
		eq(once.settings.language, "itIT")
		local char = { ui = { scale = 0.75 } }
		truthy(C().Migrate("char", char, 0, 1))
		deepEq(char, { schema = 1, ui = { scale = 0.75 } })
	end)

	it("data of version 0 written by hand becomes schema 1 and keeps its values", function()
		boot(function(M)
			M.saved = {
				AzerothThreatwardenDB = { settings = { language = "itIT", theme = "warden", effects = false } },
				AzerothThreatwardenCharDB = { ui = { shown = false, lastTab = "settings", scale = 0.8 } },
			}
		end)
		eq(AzerothThreatwardenDB.schema, 9)
		eq(C():Get("account.settings.language"), "itIT")
		eq(C():Get("account.settings.theme"), "warden")
		eq(C():Get("account.settings.effects"), false)
		eq(C():Get("char.ui.shown"), false)
		eq(C():Get("char.ui.lastTab"), "settings")
		eq(C():Get("char.ui.scale"), 0.8)
		falsy(C():IsReadOnly())
	end)

	-- A later schema, as the step of a future milestone will add it: the framework runs the steps in order on a copy.
	local calls
	local function laterSchema(M, steps)
		M.OnFilesLoaded(function()
			local Config = M.ns.Config
			Config.SCHEMAS.account = 10
			for n, fn in pairs(steps) do Config.migrations.account[n] = fn end
		end)
	end

	it("run in order from the stored version; the saved table keeps its identity", function()
		calls = {}
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 8, settings = { oldTheme = "aurora" } } }
			laterSchema(M, {
				[9] = function(db)
					calls[#calls + 1] = 9
					if db.settings.oldTheme ~= nil then db.settings.theme, db.settings.oldTheme = db.settings.oldTheme, nil end
				end,
				[10] = function(db) calls[#calls + 1] = 10 end,
			})
		end)
		deepEq(calls, { 9, 10 })
		eq(AzerothThreatwardenDB.schema, 10)
		eq(AzerothThreatwardenDB.settings.theme, "aurora")
		isNil(AzerothThreatwardenDB.settings.oldTheme)
		eq(C().db.account, AzerothThreatwardenDB)
		falsy(C():IsReadOnly("account"))
		C():Load()
		deepEq(calls, { 9, 10 }, "a second load runs no step")
	end)

	it("a step that fails leaves the saved data untouched and the variable read-only", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 8, settings = { effects = false } } }
			laterSchema(M, {
				[9] = function(db) db.settings.effects = true end,
				[10] = function(db) db.settings.theme = "aurora"; error("boom") end,
			})
		end)
		eq(AzerothThreatwardenDB.schema, 8)
		eq(AzerothThreatwardenDB.settings.effects, false)
		isNil(AzerothThreatwardenDB.settings.theme)
		truthy(C():IsReadOnly("account"))
		falsy(C():IsReadOnly("char"))
		contains(issues(), "AzerothThreatwardenDB: migration step 10 failed, read-only")
		eq(select(2, C():Set("account.settings.theme", "warden")), "read-only")
		eq(#Mock.errors, 0)
		Mock.Reload()
		matches(Mock.savedText.AzerothThreatwardenDB, '%["effects"%]=false')
		matches(Mock.savedText.AzerothThreatwardenDB, '%["schema"%]=8')
	end)

	it("a step that is missing fails the same way", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 8, settings = { theme = "aurora" } } }
			laterSchema(M, { [9] = function() end })
		end)
		truthy(C():IsReadOnly("account"))
		contains(issues(), "migration step 10 missing")
		eq(AzerothThreatwardenDB.schema, 8)
	end)
end)

describe("a newer schema (DAT-21, DAT-25)", function()
	local ACCOUNT = { schema = 10, settings = { language = "itIT", theme = "future", minimap = "x" }, future = { keep = true } }
	local CHAR = { schema = 6, ui = { lastTab = "timeline", newKey = 1 } }
	before_boot(function(M) M.saved = { AzerothThreatwardenDB = ACCOUNT, AzerothThreatwardenCharDB = CHAR } end)

	it("is never rewritten: the saved tables stay as they were", function()
		truthy(C():IsReadOnly("account"))
		truthy(C():IsReadOnly("char"))
		deepEq(AzerothThreatwardenDB, ACCOUNT)
		deepEq(AzerothThreatwardenCharDB, CHAR)
		contains(issues(), "AzerothThreatwardenDB: schema 10 is newer than 9, read-only")
		contains(issues(), "AzerothThreatwardenCharDB: schema 6 is newer than 3, read-only")
	end)

	it("the addon works on a clean copy, with its corrections and `corrupt` only in memory", function()
		ne(C().db.account, AzerothThreatwardenDB)
		eq(C():Get("account.settings.theme"), "nebula")
		eq(C():Get("account.settings.language"), "itIT", "a valid value of the newer data is used")
		eq(C():Get("char.ui.lastTab"), "monitor")
		eq(C().db.account.corrupt[1].path, "account.settings.minimap")
		isNil(AzerothThreatwardenDB.corrupt)
		eq(Mock.ns.Locale.Active(), "itIT")
	end)

	it("refuses every write", function()
		local seen = changes()
		eq(select(2, C():Set("account.settings.theme", "aurora")), "read-only")
		eq(select(2, C():Set("char.ui.locked", true)), "read-only")
		eq(select(2, C():ResetSettings()), "read-only")
		eq(select(2, C():ResetWindow()), "read-only")
		deepEq(seen, {})
	end)

	it("survives /reload and logout unchanged, and /atw debug says so", function()
		Mock.Reload()
		deepEq(AzerothThreatwardenDB, ACCOUNT)
		Mock.Relog(3600)
		deepEq(AzerothThreatwardenCharDB, CHAR)
		local text = report()
		contains(text, "AzerothThreatwardenDB: schema found 10, current 9, about ")
		contains(text, "READ-ONLY: saved by a newer version, never rewritten")
	end)
end)

describe("reload and logout (DAT-23)", function()
	it("keep every value written through Set", function()
		truthy(C():Set("account.settings.language", "itIT"))
		truthy(C():Set("account.settings.theme", "aurora"))
		truthy(C():Set("account.settings.minimap.minimapPos", 45.5))
		truthy(C():Set("char.ui.scale", 1.5))
		truthy(C():Set("char.ui.pos", { point = "TOPLEFT", relativePoint = "TOPLEFT", x = 100, y = -200 }))
		truthy(C():Set("char.ui.size.compact", { w = 320, h = 240 }))
		truthy(C():Set("char.ui.lastPage", "about"))
		Mock.Reload()
		eq(C():Get("account.settings.language"), "itIT")
		eq(C():Get("account.settings.theme"), "aurora")
		eq(C():Get("account.settings.minimap.minimapPos"), 45.5)
		eq(C():Get("char.ui.scale"), 1.5)
		deepEq(C():Get("char.ui.pos"), { point = "TOPLEFT", relativePoint = "TOPLEFT", x = 100, y = -200 })
		deepEq(C():Get("char.ui.size.compact"), { w = 320, h = 240 })
		Mock.Relog(86400)
		eq(C():Get("char.ui.lastPage"), "about")
		eq(C():Get("account.settings.theme"), "aurora")
		eq(#C().issues, 0)
	end)

	it("change nothing on clean data: two round trips write the same text", function()
		Mock.Reload()
		local account, char = Mock.savedText.AzerothThreatwardenDB, Mock.savedText.AzerothThreatwardenCharDB
		Mock.Reload()
		eq(Mock.savedText.AzerothThreatwardenDB, account)
		eq(Mock.savedText.AzerothThreatwardenCharDB, char)
		eq(#C().issues, 0)
	end)
end)

describe("the resets", function()
	it("Reset settings puts account.settings back, empties `corrupt` and keeps unknown keys", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 1, corrupt = { { path = "p" } },
				settings = { theme = "aurora", language = "itIT", minimap = { hide = true, lock = true } } } }
		end)
		local seen = changes()
		truthy(C():ResetSettings())
		eq(C():Get("account.settings.theme"), "nebula")
		eq(C():Get("account.settings.language"), "auto")
		eq(C():Get("account.settings.minimap.hide"), false)
		eq(AzerothThreatwardenDB.settings.minimap.lock, true)
		deepEq(AzerothThreatwardenDB.corrupt, {})
		table.sort(seen)
		deepEq(seen, { "account.settings.language", "account.settings.minimap.hide", "account.settings.theme" })
	end)

	it("/atw reset's ResetWindow puts back position, sizes and scale only", function()
		truthy(C():Set("char.ui.pos", { point = "TOP", relativePoint = "TOP", x = 1, y = 1 }))
		truthy(C():Set("char.ui.size.wide", { w = 600, h = 600 }))
		truthy(C():Set("char.ui.scale", 1.2))
		truthy(C():Set("char.ui.locked", true))
		truthy(C():Set("char.ui.lastTab", "settings"))
		truthy(C():ResetWindow())
		isNil(C():Get("char.ui.pos"))
		isNil(C():Get("char.ui.size.wide"))
		eq(C():Get("char.ui.scale"), 1.0)
		eq(C():Get("char.ui.locked"), true)
		eq(C():Get("char.ui.lastTab"), "settings")
	end)
end)

describe("the saved data in /atw debug (SPEC-01 §9)", function()
	it("estimates the size of what is saved", function()
		eq(C().EstimateSize("abc"), 6)
		eq(C().EstimateSize(true), 8)
		truthy(C().EstimateSize({ a = 1, b = { "x" } }) > 20)
		local loop = {}
		loop.self = loop
		truthy(C().EstimateSize(loop) > 0, "a circular table ends")
		matches(report(), "AzerothThreatwardenDB: schema found none, current 9, about %d+%.%d KB\n")
	end)

	it("lists the `corrupt` entries by path and type, never their content or a name", function()
		boot(function(M)
			M.player.name = "Uniquehero"
			M.saved = { AzerothThreatwardenCharDB = { schema = 1, ui = { pos = { point = "Uniquehero" } } } }
		end)
		local text = report()
		contains(text, "corrupt entries: 1 (at most 5 kept)\n  char.ui.pos: table found")
		contains(text, "problems corrected at load: 1\n  char.ui.pos: reset (bad shape)")
		falsy(text:find("Uniquehero", 1, true))
	end)
end)

describe("schema 2: the monitor settings (SPEC-02 §3.5)", function()
	local P = "account.settings.monitor."
	local DEFAULTS = { warning = 82, danger = 91, rate = 5, maxUnits = 40, show = "auto", hideDelay = 10, sort = "relative",
		pinSelf = false, followTargetOfTarget = true }

	it("are added with their defaults, which are the one place of Q7, Q13 and Q14", function()
		deepEq(C():Get("account.settings.monitor"), DEFAULTS)
		deepEq(C().MONITOR_DEFAULTS, DEFAULTS)
		eq(Mock.ns.ThreatState.DEFAULTS.warning, 82)
		eq(Mock.ns.ThreatState.DEFAULTS.danger, 91)
		eq(Mock.ns.ThreatScanner.DEFAULTS.rate, 5)
		eq(Mock.ns.ThreatScanner.DEFAULTS.maxUnits, 40)
	end)

	it("migrate data of schema 1 (1 -> 2), keeping every value, once", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 1, future = 7,
				settings = { theme = "aurora", language = "itIT", minimap = { hide = true } } } }
		end)
		eq(AzerothThreatwardenDB.schema, 9)
		eq(C().found.account, 1)
		eq(AzerothThreatwardenDB.settings.theme, "aurora")
		eq(AzerothThreatwardenDB.settings.language, "itIT")
		eq(AzerothThreatwardenDB.settings.minimap.hide, true)
		eq(AzerothThreatwardenDB.future, 7)
		deepEq(AzerothThreatwardenDB.settings.monitor, DEFAULTS)
		falsy(C():IsReadOnly())
		eq(#C().issues, 0)
		Mock.Reload()
		eq(C().found.account, 9)
		deepEq(AzerothThreatwardenDB.settings.monitor, DEFAULTS)
	end)

	it("step 2 is idempotent on data that already has the settings", function()
		local data = { schema = 1, settings = { monitor = { warning = 60 } } }
		truthy(C().Migrate("account", data, 1, 2))
		local twice = C().Copy(data)
		C().migrations.account[2](twice)
		deepEq(twice, data)
		eq(data.settings.monitor.warning, 60)
		eq(data.schema, 2)
	end)

		it("accept the values within their ranges and refuse the others", function()
		local cases = {
			{ "rate", { 2, 10 }, { 1, 11, 2.5, "5" } },
			{ "maxUnits", { 5, 40 }, { 4, 41, 7.5, false } },
			{ "show", { "auto", "always", "manual" }, { "never", 1 } },
			{ "sort", { "relative", "absolute", "risk", "change" }, { "name", true } },
			{ "pinSelf", { true, false }, { "yes", 1 } },
			{ "followTargetOfTarget", { false, true }, { "no", 0 } },
			{ "warning", { 50, 86 }, { 49, 100, 80.5, "80" } },
			{ "danger", { 100, 95 }, { 59, 101, 95.5, nil } },
		}
		for _, case in ipairs(cases) do
			local key, good, bad = case[1], case[2], case[3]
			for _, value in ipairs(good) do
				truthy(C():Set(P .. key, value), key .. " " .. tostring(value))
				eq(C():Get(P .. key), value)
			end
			for _, value in pairs(bad) do
				local stored = C():Get(P .. key)
				falsy(C():Set(P .. key, value), key .. " " .. tostring(value))
				eq(C():Get(P .. key), stored)
			end
		end
		eq(select(2, C():Set("account.settings.monitor", {})), "not a value")
	end)

	it("keep danger at least 5 above warning in Set and SetThresholds", function()
		eq(select(2, C():Set(P .. "warning", 91)), "danger less than 5 above warning")
		eq(select(2, C():Set(P .. "danger", 84)), "danger less than 5 above warning")
		truthy(C():Set(P .. "warning", 86))
		local seen = {}
		Mock.ns.Bus.On("CONFIG_CHANGED", function(path)
			seen[#seen + 1] = path
			eq(C():Get(P .. "warning"), 60, "both stored before anyone hears")
			eq(C():Get(P .. "danger"), 65)
		end)
		truthy(C():SetThresholds(60, 65))
		deepEq(seen, { P .. "warning", P .. "danger" })
		truthy(C():SetThresholds(60, 65))
		eq(#seen, 2, "nothing changed, nothing said")
		falsy(C():SetThresholds(60, 64))
		falsy(C():SetThresholds(45, 90))
		falsy(C():SetThresholds(97, 102))
		eq(C():Get(P .. "warning"), 60)
		eq(#Mock.errors, 0)
	end)

	it("go back to the defaults at load when wrong, the thresholds together", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 2, settings = { monitor = { warning = 90, danger = 92,
				rate = 30, maxUnits = 2, show = "never", sort = 3, pinSelf = "x", followTargetOfTarget = 0,
				other = 1 } } } }
		end)
		local want = C().Copy(DEFAULTS)
		want.other = 1
		deepEq(AzerothThreatwardenDB.settings.monitor, want)
		contains(issues(), "account.settings.monitor: thresholds reset")
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 2, settings = { monitor = { warning = 70, danger = 59 } } } }
		end)
		eq(C():Get(P .. "warning"), 70)
		eq(C():Get(P .. "danger"), 91, "a single wrong threshold keeps the other")
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 2, settings = { monitor = "x" } } } end)
		deepEq(AzerothThreatwardenDB.settings.monitor, DEFAULTS)
		eq(AzerothThreatwardenDB.corrupt[1].path, "account.settings.monitor")
	end)

	it("come back with Reset settings", function()
		truthy(C():SetThresholds(60, 70))
		truthy(C():Set(P .. "show", "manual"))
		truthy(C():ResetSettings())
		deepEq(C():Get("account.settings.monitor"), DEFAULTS)
	end)

	it("are refused on read-only data", function()
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 10 } } end)
		eq(select(2, C():SetThresholds(60, 70)), "read-only")
		eq(select(2, C():Set(P .. "rate", 3)), "read-only")
	end)

	it("survive a /reload and reach the monitor", function()
		truthy(C():SetThresholds(70, 90))
		truthy(C():Set(P .. "rate", 8))
		truthy(C():Set(P .. "maxUnits", 12))
		Mock.Reload()
		deepEq({ Mock.ns.ThreatState.Thresholds() }, { 70, 90 })
		boot(function(M)
			M.features = { monitor = true }
			M.saved = { AzerothThreatwardenDB = { schema = 2, settings = { monitor = { rate = 8, maxUnits = 12 } } } }
		end)
		eq(Mock.ns.ThreatScanner.Rate(), 8)
		eq(Mock.ns.ThreatScanner.MaxUnits(), 12)
	end)
end)

describe("schema 3: the alert settings (SPEC-02 §3.6, SPEC-04 §4.1)", function()
	local P = "account.settings.alerts."
	local DEFAULTS = { enabled = true, window = true, visual = true, sound = false, cooldown = 8, others = "tank",
		pet = true, onlyTarget = true }

	it("are added with their defaults, which are the one place of Q12", function()
		deepEq(C():Get("account.settings.alerts"), DEFAULTS)
		deepEq(C().ALERTS_DEFAULTS, DEFAULTS)
		eq(Mock.ns.Alerts.Cooldown(), 8)
		deepEq(C():Get("account.settings.coach"), { enabled = true }, "the Coach's, M3.3")
		deepEq(C().COACH_DEFAULTS, { enabled = true })
	end)

	it("migrate data of schema 2 (2 -> 3), keeping every value, once", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 2, future = 7,
				settings = { theme = "aurora", monitor = { warning = 70, show = "manual" } } } }
		end)
		eq(AzerothThreatwardenDB.schema, 9)
		eq(C().found.account, 2)
		eq(AzerothThreatwardenDB.settings.theme, "aurora")
		eq(AzerothThreatwardenDB.settings.monitor.warning, 70)
		eq(AzerothThreatwardenDB.settings.monitor.show, "manual")
		eq(AzerothThreatwardenDB.future, 7)
		deepEq(AzerothThreatwardenDB.settings.alerts, DEFAULTS)
		falsy(C():IsReadOnly())
		eq(#C().issues, 0)
		Mock.Reload()
		eq(C().found.account, 9)
		deepEq(AzerothThreatwardenDB.settings.alerts, DEFAULTS)
	end)

	it("step 3 is idempotent on data that already has the settings", function()
		local data = { schema = 2, settings = { alerts = { sound = true } } }
		truthy(C().Migrate("account", data, 2, 3))
		local twice = C().Copy(data)
		C().migrations.account[3](twice)
		deepEq(twice, data)
		eq(data.settings.alerts.sound, true)
		eq(data.schema, 3)
	end)

		it("accept the values within their ranges and refuse the others", function()
		local cases = {
			{ "enabled", { false, true }, { "no", 0 } },
			{ "window", { false, true }, { "yes", 1 } },
			{ "visual", { false, true }, { "yes" } },
			{ "sound", { true, false }, { 1 } },
			{ "cooldown", { 3, 30 }, { 2, 31, 5.5, "8" } },
			{ "others", { "tank", "always", "never" }, { "sometimes", true } },
			{ "pet", { false, true }, { "no" } },
		}
		for _, case in ipairs(cases) do
			local key, good, bad = case[1], case[2], case[3]
			for _, value in ipairs(good) do
				truthy(C():Set(P .. key, value), key .. " " .. tostring(value))
				eq(C():Get(P .. key), value)
			end
			for _, value in ipairs(bad) do
				local stored = C():Get(P .. key)
				falsy(C():Set(P .. key, value), key .. " " .. tostring(value))
				eq(C():Get(P .. key), stored)
			end
		end
		eq(select(2, C():Set("account.settings.alerts", {})), "not a value")
	end)

	it("go back to the defaults at load when wrong, and with Reset settings", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 3, settings = { alerts = { enabled = "x", cooldown = 1,
				others = "x", other = 2 } } } }
		end)
		local want = C().Copy(DEFAULTS)
		want.other = 2
		deepEq(AzerothThreatwardenDB.settings.alerts, want)
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 3, settings = { alerts = 3 } } } end)
		deepEq(AzerothThreatwardenDB.settings.alerts, DEFAULTS)
		truthy(C():Set(P .. "sound", true))
		truthy(C():Set(P .. "cooldown", 12))
		truthy(C():ResetSettings())
		deepEq(C():Get("account.settings.alerts"), DEFAULTS)
	end)

	it("survive a /reload and reach the alerts", function()
		truthy(C():Set(P .. "cooldown", 20))
		Mock.Reload()
		eq(C():Get(P .. "cooldown"), 20)
		eq(Mock.ns.Alerts.Cooldown(), 20)
	end)
end)

describe("schema 3: the Coach settings (SPEC-02 §3.6, SPEC-04 §4.1)", function()
	before_boot(function(M) M.features = { monitor = true, coach = true } end)
	local PATH = "account.settings.coach.enabled"

	it("are added with their default, migrated from schema 2 and kept through a /reload", function()
		eq(C():Get(PATH), true)
		eq(Mock.ns.Coach.Enabled(), true)
		boot(function(M)
			M.features = { monitor = true, coach = true }
			M.saved = { AzerothThreatwardenDB = { schema = 2, settings = { theme = "aurora" } } }
		end)
		eq(AzerothThreatwardenDB.schema, 9)
		deepEq(AzerothThreatwardenDB.settings.coach, { enabled = true })
		eq(#C().issues, 0)
		truthy(C():Set(PATH, false))
		eq(Mock.ns.Coach.Enabled(), false)
		Mock.Reload()
		eq(C():Get(PATH), false)
		eq(Mock.ns.Coach.Enabled(), false)
	end)

	it("refuse a wrong value, and go back to the default at load and with Reset settings", function()
		falsy(C():Set(PATH, "no"))
		falsy(C():Set(PATH, 0))
		eq(C():Get(PATH), true)
		eq(select(2, C():Set("account.settings.coach", {})), "not a value")
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 3, settings = { coach = { enabled = "x", other = 1 } } } }
		end)
		deepEq(AzerothThreatwardenDB.settings.coach, { enabled = true, other = 1 })
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 3, settings = { coach = 5 } } } end)
		deepEq(AzerothThreatwardenDB.settings.coach, { enabled = true })
		truthy(C():Set(PATH, false))
		truthy(C():ResetSettings())
		eq(C():Get(PATH), true)
	end)
end)

describe("schema 5: the thresholds decided by the owner (SPEC-09 Q7, 2026-11-26)", function()
	local P = "account.settings.monitor."

	it("are 82 / 91 for a new player, and the old defaults are 80 / 95", function()
		eq(C():Get(P .. "warning"), 82)
		eq(C():Get(P .. "danger"), 91)
		deepEq(C().OLD_THRESHOLDS, { warning = 80, danger = 95 })
		eq(C().SCHEMAS.account, 9)
		eq(#C().issues, 0)
	end)

	it("move the old defaults 80 / 95 that schema 4 saved to 82 / 91, keeping every other value, once", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 4, future = 7, settings = { theme = "aurora",
				monitor = { warning = 80, danger = 95, rate = 8, sort = "risk" } } } }
		end)
		eq(AzerothThreatwardenDB.schema, 9)
		eq(C().found.account, 4)
		eq(C():Get(P .. "warning"), 82)
		eq(C():Get(P .. "danger"), 91)
		eq(C():Get(P .. "rate"), 8)
		eq(C():Get(P .. "sort"), "risk")
		eq(AzerothThreatwardenDB.settings.theme, "aurora")
		eq(AzerothThreatwardenDB.future, 7)
		eq(#C().issues, 0)
		eq(Mock.ns.ThreatState.Thresholds(), 82)
		Mock.Reload()
		eq(C().found.account, 9)
		eq(C():Get(P .. "warning"), 82)
	end)

	it("never touch thresholds the player chose, even one of the two", function()
		for _, pair in ipairs({ { 80, 90 }, { 75, 95 }, { 70, 85 }, { 82, 91 }, { 90, 95 } }) do
			boot(function(M)
				M.saved = { AzerothThreatwardenDB = { schema = 4,
					settings = { monitor = { warning = pair[1], danger = pair[2] } } } }
			end)
			eq(C():Get(P .. "warning"), pair[1], pair[1] .. "/" .. pair[2])
			eq(C():Get(P .. "danger"), pair[2], pair[1] .. "/" .. pair[2])
			eq(#C().issues, 0)
		end
	end)

	it("a 80 / 95 chosen again after the move stays: the step runs once", function()
		truthy(C():SetThresholds(80, 95))
		Mock.Reload()
		eq(C():Get(P .. "warning"), 80)
		eq(C():Get(P .. "danger"), 95)
	end)

	it("give the new defaults to data of older schemas, which never saved thresholds or saved the old ones", function()
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 1, settings = { theme = "warden" } } } end)
		eq(C():Get(P .. "warning"), 82)
		eq(C():Get(P .. "danger"), 91)
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 2, settings = { monitor = { warning = 80, danger = 95 } } } }
		end)
		eq(C():Get(P .. "warning"), 82)
		eq(C():Get(P .. "danger"), 91)
	end)

	it("step 5 is idempotent and safe on data without settings", function()
		local data = { schema = 4, settings = { monitor = { warning = 80, danger = 95, rate = 3 } } }
		truthy(C().Migrate("account", data, 4, 5))
		deepEq(data.settings.monitor, { warning = 82, danger = 91, rate = 3 })
		eq(data.schema, 5)
		local twice = C().Copy(data)
		C().migrations.account[5](twice)
		deepEq(twice, data)
		for _, odd in ipairs({ {}, { settings = "x" }, { settings = { monitor = 3 } } }) do
			truthy(C().Migrate("account", odd, 4, 5))
		end
	end)

	it("never rewrite data of a newer schema", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 10, settings = { monitor = { warning = 80, danger = 95 } } } }
		end)
		truthy(C():IsReadOnly("account"))
		eq(AzerothThreatwardenDB.settings.monitor.warning, 80)
		eq(AzerothThreatwardenDB.settings.monitor.danger, 95)
	end)
end)

describe("schema 4: recording and sessions (SPEC-02 §3.7, SPEC-05 §2.3)", function()
	local P = "account.settings.recording."
	local DEFAULTS = { enabled = true, when = "group", rate = 2, maxSessions = 25, maxKB = 2048, notice = true }

	it("are added with their defaults, which are the one place of Q8 and Q16", function()
		deepEq(C():Get("account.settings.recording"), DEFAULTS)
		deepEq(C().RECORDING_DEFAULTS, DEFAULTS)
		deepEq(AzerothThreatwardenDB.sessions, {})
		deepEq(C().RECORD_WHEN, { "group", "instance", "always" })
		eq(C().SCHEMAS.account, 9)
		eq(C().SCHEMAS.char, 3)
	end)

	it("migrate data of schema 3 (3 -> 4) without sessions, keeping every value, once", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 3, future = 7,
				settings = { theme = "aurora", alerts = { cooldown = 12 }, coach = { enabled = false } } } }
		end)
		eq(AzerothThreatwardenDB.schema, 9)
		eq(C().found.account, 3)
		eq(AzerothThreatwardenDB.settings.theme, "aurora")
		eq(AzerothThreatwardenDB.settings.alerts.cooldown, 12)
		eq(AzerothThreatwardenDB.settings.coach.enabled, false)
		eq(AzerothThreatwardenDB.future, 7)
		deepEq(AzerothThreatwardenDB.settings.recording, DEFAULTS)
		deepEq(AzerothThreatwardenDB.sessions, {})
		eq(#C().issues, 0)
		Mock.Reload()
		eq(C().found.account, 9)
		deepEq(AzerothThreatwardenDB.sessions, {})
	end)

	it("migrate data of schema 3 that already has `sessions`, which stays as it is (Storage checks it)", function()
		local old = { { id = "1-1", state = "complete", odd = true }, "not a session" }
		boot(function(M)
			M.features = { recording = false }   -- the migration alone, without the checks of Storage
			M.saved = { AzerothThreatwardenDB = { schema = 3, sessions = old } }
		end)
		eq(AzerothThreatwardenDB.schema, 9)
		deepEq(AzerothThreatwardenDB.sessions, old)
		eq(#C().issues, 0)
	end)

	it("step 4 is idempotent", function()
		local data = { schema = 3, settings = { recording = { rate = 4 } }, sessions = { { id = "x" } } }
		truthy(C().Migrate("account", data, 3, 4))
		local twice = C().Copy(data)
		C().migrations.account[4](twice)
		deepEq(twice, data)
		eq(data.schema, 4)
	end)

	it("set `sessions` that is not a table aside with its type only, and start a new one", function()
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 4, sessions = "broken" } } end)
		deepEq(AzerothThreatwardenDB.sessions, {})
		local entry = AzerothThreatwardenDB.corrupt[1]
		eq(entry.path, "account.sessions")
		eq(entry.kind, "string")
		isNil(entry.data)
		contains(issues(), "account.sessions: reset (expected table, got string)")
	end)

	it("accept the values within their ranges and refuse the others", function()
		local cases = {
			{ "enabled", { false, true }, { "no", 0 } },
			{ "when", { "instance", "always", "group" }, { "raid", 1 } },
			{ "rate", { 1, 5 }, { 0, 6, 2.5 } },
			{ "maxSessions", { 5, 100 }, { 4, 101 } },
			{ "maxKB", { 512, 8192 }, { 511, 8193 } },
			{ "notice", { true, false }, { "yes" } },
		}
		for _, case in ipairs(cases) do
			local key, good, bad = case[1], case[2], case[3]
			for _, value in ipairs(good) do
				truthy(C():Set(P .. key, value), key .. " " .. tostring(value))
				eq(C():Get(P .. key), value)
			end
			for _, value in ipairs(bad) do
				local stored = C():Get(P .. key)
				falsy(C():Set(P .. key, value), key .. " " .. tostring(value))
				eq(C():Get(P .. key), stored)
			end
		end
		eq(select(2, C():Set("account.settings.recording", {})), "not a value")
		eq(select(2, C():Set("account.sessions", {})), "not a value")
	end)

	it("go back to the defaults at load when wrong, and with Reset settings, which keeps the sessions", function()
		boot(function(M)
			M.features = { recording = false }
			M.saved = { AzerothThreatwardenDB = { schema = 4, settings = { recording = { rate = 9, when = "x" } },
				sessions = { { id = "keep" } } } }
		end)
		deepEq(AzerothThreatwardenDB.settings.recording, DEFAULTS)
		truthy(C():Set(P .. "maxKB", 4096))
		truthy(C():ResetSettings())
		deepEq(C():Get("account.settings.recording"), DEFAULTS)
		eq(AzerothThreatwardenDB.sessions[1].id, "keep")
	end)

	it("accept the Reports tab as the last tab (M4)", function()
		truthy(C():Set("char.ui.lastTab", "reports"))
		Mock.Reload()
		eq(C():Get("char.ui.lastTab"), "reports")
	end)
end)

describe("character schema 2: the replay window (SPEC-02 §3.9)", function()
	it("adds ui.replay with its speed, no place and no size", function()
		eq(C().SCHEMAS.char, 3)
		eq(AzerothThreatwardenCharDB.schema, 3)
		deepEq(C():Get("char.ui.replay"), { speed = 1 })
		isNil(C():Get("char.ui.replay.pos"))
		isNil(C():Get("char.ui.replay.size"))
	end)

	it("migrates data of schema 1 (1 -> 2), keeping every value, once", function()
		local CHAR = { schema = 1, future = 7, ui = { shown = false, scale = 1.25, lastTab = "settings", newKey = "x",
			pos = { point = "TOP", relativePoint = "TOP", x = 4, y = -5 }, size = { wide = { w = 600, h = 500 } } } }
		boot(function(M) M.saved = { AzerothThreatwardenCharDB = CHAR } end)
		eq(C().found.char, 1)
		falsy(C():IsReadOnly("char"))
		eq(AzerothThreatwardenCharDB.schema, 3)
		eq(AzerothThreatwardenCharDB.future, 7)
		eq(AzerothThreatwardenCharDB.ui.newKey, "x")
		eq(AzerothThreatwardenCharDB.ui.shown, false)
		eq(AzerothThreatwardenCharDB.ui.scale, 1.25)
		deepEq(AzerothThreatwardenCharDB.ui.pos, { point = "TOP", relativePoint = "TOP", x = 4, y = -5 })
		deepEq(AzerothThreatwardenCharDB.ui.size, { wide = { w = 600, h = 500 } })
		deepEq(AzerothThreatwardenCharDB.ui.replay, { speed = 1 })
		eq(#C().issues, 0)
		Mock.Reload()
		eq(AzerothThreatwardenCharDB.schema, 3)
		eq(C().found.char, 3)
	end)

	it("migrates data that already has a ui.replay key, keeping what is valid in it", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenCharDB = { schema = 1, ui = { replay = { speed = 4, extra = true,
				pos = { point = "CENTER", relativePoint = "CENTER", x = 1, y = 2 }, size = { w = 900, h = 600 } } } } }
		end)
		local r = AzerothThreatwardenCharDB.ui.replay
		eq(r.speed, 4)
		eq(r.extra, true)
		deepEq(r.pos, { point = "CENTER", relativePoint = "CENTER", x = 1, y = 2 })
		deepEq(r.size, { w = 900, h = 600 })
		eq(#C().issues, 0)
		local twice = C().Copy(AzerothThreatwardenCharDB)
		C().migrations.char[2](twice)
		deepEq(twice, AzerothThreatwardenCharDB, "the step is idempotent")
	end)

	it("brings wrong values back, the size within its limits, a damaged table set aside", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenCharDB = { schema = 2, ui = { replay = { speed = 3, pos = "x",
				size = { w = 100, h = 5000 } } } } }
		end)
		deepEq(C():Get("char.ui.replay"), { speed = 1, size = { w = 640, h = 1000 } })
		contains(issues(), "char.ui.replay.speed: reset (not an allowed value)")
		contains(issues(), "char.ui.replay.size: brought within the limits")
		boot(function(M) M.saved = { AzerothThreatwardenCharDB = { schema = 2, ui = { replay = 5 } } } end)
		deepEq(C():Get("char.ui.replay"), { speed = 1 })
		contains(issues(), "char.ui.replay: reset (expected table, got number)")
	end)

	it("takes the speeds of the replay and the limits of the size, and refuses the others", function()
		for _, speed in ipairs({ 2, 4, 8, 1 }) do truthy(C():Set("char.ui.replay.speed", speed), speed) end
		for _, bad in ipairs({ 0, 3, 16, "2", 1.5 }) do falsy(C():Set("char.ui.replay.speed", bad), tostring(bad)) end
		truthy(C():Set("char.ui.replay.size", { w = 9000, h = 10 }))
		deepEq(C():Get("char.ui.replay.size"), { w = 1400, h = 420 })
		falsy(C():Set("char.ui.replay", {}), "a container")
		falsy(C():Set("char.ui.replay.pos", { point = "MIDDLE" }))
	end)

	it("works read-only on data of a newer schema", function()
		boot(function(M) M.saved = { AzerothThreatwardenCharDB = { schema = 4, ui = { replay = { speed = 8 } } } } end)
		truthy(C():IsReadOnly("char"))
		eq(C():Get("char.ui.replay.speed"), 8)
		eq(select(2, C():Set("char.ui.replay.speed", 2)), "read-only")
		eq(AzerothThreatwardenCharDB.ui.replay.speed, 8)
	end)
end)

describe("schema 6: the other mobs and the alerts about them (SPEC-02 §3.10, SPEC-07 §1.9)", function()
	local P = "account.settings.mobs."
	local DEFAULTS = { enabled = true, max = 8, nameplates = true, preAggro = false }

	it("adds settings.mobs and alerts.onlyTarget with their defaults, the one place of Q26", function()
		eq(C().SCHEMAS.account, 9)
		eq(C().SCHEMAS.char, 3, "the character schema is 3 since M8.2")
		deepEq(C():Get("account.settings.mobs"), DEFAULTS)
		deepEq(C().MOBS_DEFAULTS, DEFAULTS)
		deepEq(C().MOBS, { max = { min = 2, max = 12 } })
		eq(C():Get("account.settings.alerts.onlyTarget"), true)
		eq(C().ALERTS_DEFAULTS.onlyTarget, true)
		eq(#C().issues, 0)
	end)

	it("is written with the multitarget switch off too (as schema 3 with the alerts off)", function()
		boot(function(M) M.features = { multitarget = false } end)
		eq(AzerothThreatwardenDB.schema, 9)
		deepEq(AzerothThreatwardenDB.settings.mobs, DEFAULTS)
	end)

	it("migrates data of schema 5 (5 -> 6), keeping every value and the sessions, once", function()
		boot(function(M)
			M.features = { recording = false }   -- the migration alone, without the checks of Storage
			M.saved = { AzerothThreatwardenDB = { schema = 5, future = 7, sessions = { { id = "keep" } },
				settings = { theme = "warden", monitor = { warning = 70, danger = 85 }, alerts = { cooldown = 12, sound = true },
					recording = { maxKB = 4096 } } } }
		end)
		eq(AzerothThreatwardenDB.schema, 9)
		eq(C().found.account, 5)
		eq(AzerothThreatwardenDB.future, 7)
		eq(AzerothThreatwardenDB.sessions[1].id, "keep")
		eq(C():Get("account.settings.theme"), "warden")
		eq(C():Get("account.settings.monitor.warning"), 70)
		eq(C():Get("account.settings.monitor.danger"), 85)
		eq(C():Get("account.settings.alerts.cooldown"), 12)
		eq(C():Get("account.settings.alerts.sound"), true)
		eq(C():Get("account.settings.alerts.onlyTarget"), true)
		eq(C():Get("account.settings.recording.maxKB"), 4096)
		deepEq(AzerothThreatwardenDB.settings.mobs, DEFAULTS)
		falsy(C():IsReadOnly())
		eq(#C().issues, 0)
		Mock.Reload()
		eq(C().found.account, 9)
		deepEq(AzerothThreatwardenDB.settings.mobs, DEFAULTS)
	end)

	it("adds mobs.preAggro to data of the schema in force, off, in the profiles too, once (M13.4, no new schema)", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { mobs = { enabled = false, max = 4, nameplates = true } } } }
		end)
		eq(C().found.account, 9)
		eq(C():Get(P .. "preAggro"), false)
		eq(C():Get(P .. "enabled"), false)
		eq(C():Get(P .. "max"), 4)
		for _, id in ipairs(C().PROFILE_IDS) do eq(AzerothThreatwardenDB.profiles[id].mobs.preAggro, false, id) end
		truthy(C():Set(P .. "preAggro", true))
		falsy(C():Set(P .. "preAggro", 1))
		Mock.Reload()
		eq(C():Get(P .. "preAggro"), true, "kept")
		eq(#C().issues, 0)
	end)

	it("keeps what a schema 5 already had under the new keys, within the rules", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 5, settings = { mobs = { max = 4, extra = "x" },
				alerts = { onlyTarget = false } } } }
		end)
		eq(C():Get(P .. "max"), 4)
		eq(C():Get(P .. "enabled"), true)
		eq(AzerothThreatwardenDB.settings.mobs.extra, "x", "an unknown key stays")
		eq(C():Get("account.settings.alerts.onlyTarget"), false)
	end)

	it("step 6 is idempotent and changes nothing", function()
		local data = { schema = 5, settings = { mobs = { max = 3 }, monitor = { rate = 4 } } }
		local before = C().Copy(data)
		truthy(C().Migrate("account", data, 5, 6))
		eq(data.schema, 6)
		before.schema = 6
		deepEq(data, before)
		local twice = C().Copy(data)
		C().migrations.account[6](twice)
		deepEq(twice, data)
		for _, odd in ipairs({ {}, { settings = "x" }, { settings = { mobs = 3 } } }) do
			truthy(C().Migrate("account", odd, 5, 6))
		end
	end)

	it("accept the values within their ranges and refuse the others", function()
		local cases = {
			{ "enabled", { false, true }, { "no", 0 } },
			{ "max", { 2, 12, 8 }, { 1, 13, 4.5, "8" } },
			{ "nameplates", { false, true }, { 1 } },
		}
		for _, case in ipairs(cases) do
			local key, good, bad = case[1], case[2], case[3]
			for _, value in ipairs(good) do
				truthy(C():Set(P .. key, value), key .. " " .. tostring(value))
				eq(C():Get(P .. key), value)
			end
			for _, value in ipairs(bad) do
				local stored = C():Get(P .. key)
				falsy(C():Set(P .. key, value), key .. " " .. tostring(value))
				eq(C():Get(P .. key), stored)
			end
		end
		falsy(C():Set("account.settings.alerts.onlyTarget", "no"))
		truthy(C():Set("account.settings.alerts.onlyTarget", false))
		eq(select(2, C():Set("account.settings.mobs", {})), "not a value")
	end)

	it("go back to the defaults at load when wrong, and with Reset settings", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 6, settings = { mobs = { enabled = "x", max = 40,
				nameplates = 1 }, alerts = { onlyTarget = 3 } } } }
		end)
		deepEq(AzerothThreatwardenDB.settings.mobs, DEFAULTS)
		eq(AzerothThreatwardenDB.settings.alerts.onlyTarget, true)
		contains(issues(), "account.settings.mobs.max: reset (above 12)")
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 6, settings = { mobs = "broken" } } } end)
		deepEq(AzerothThreatwardenDB.settings.mobs, DEFAULTS)
		truthy(C():Set(P .. "max", 3))
		truthy(C():Set(P .. "nameplates", false))
		truthy(C():ResetSettings())
		deepEq(C():Get("account.settings.mobs"), DEFAULTS)
	end)

	it("survive a /reload and reach the tracker", function()
		boot(function(M) M.features = { monitor = true, multitarget = true } end)
		truthy(C():Set(P .. "max", 5))
		truthy(C():Set(P .. "nameplates", false))
		Mock.Reload()
		eq(C():Get(P .. "max"), 5)
		eq(Mock.ns.MobTracker.Max(), 5)
		eq(Mock.ns.MobTracker.Nameplates(), false)
	end)

	it("are read-only in data of a newer schema", function()
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 10, settings = { mobs = { max = 3 } } } } end)
		truthy(C():IsReadOnly("account"))
		eq(C():Get(P .. "max"), 3)
		eq(select(2, C():Set(P .. "max", 4)), "read-only")
		eq(AzerothThreatwardenDB.settings.mobs.max, 3)
	end)
end)

describe("account schema 7 and character schema 3: profiles, heatmap, palette, marks (SPEC-02 §3.11)", function()
	it("add every key of M8.2-M8.4 with its default, the one place of Q28-Q30", function()
		eq(C().SCHEMAS.account, 9)
		eq(C().SCHEMAS.char, 3)
		deepEq(C():Get("account.settings.heatmap"), { rows = true, raidFrames = false })
		deepEq(C().HEATMAP_DEFAULTS, { rows = true, raidFrames = false })
		eq(C():Get("account.settings.palette"), "standard")
		eq(C():Get("account.settings.marks"), "both")
		deepEq(C().PALETTES, { "standard", "redgreen", "blueyellow" })
		deepEq(C().MARKS, { "both", "text", "icons" })
		deepEq(C().PROFILE_IDS, { "tank", "healer", "damager" })
		eq(#C().PROFILE_KEYS, 37, "18, the role signals (M12.2), the pre-aggro line (M13.4), the five advice keys (M16.5), the six tactics keys (M17.5) and the four functions of M23.2")
		for _, id in ipairs(C().PROFILE_IDS) do deepEq(AzerothThreatwardenDB.profiles[id], C().PRESETS[id], id) end
		deepEq(AzerothThreatwardenCharDB.profile, { auto = true })
		isNil(C():Get("char.profile.active"))
		eq(#C().issues, 0)
	end)

	it("are written with the profiles, heatmap and accessibility switches off", function()
		boot(function(M) M.features = { profiles = false, heatmap = false } end)
		eq(AzerothThreatwardenDB.schema, 9)
		eq(AzerothThreatwardenCharDB.schema, 3)
		notNil(AzerothThreatwardenDB.profiles.tank)
	end)

	it("the profiles keep no key outside PROFILE_KEYS, and none of the person's or the computer's", function()
		local P = C().PRESETS.tank
		for _, key in ipairs({ "language", "theme", "effects", "animations", "font", "palette", "marks", "activeColour", "minimap",
			"recording" }) do
			isNil(P[key], key)
		end
		for _, key in ipairs({ "rate", "maxUnits", "show", "followTargetOfTarget" }) do isNil(P.monitor[key], key) end
		isNil(P.mobs.max)
		isNil(P.mobs.nameplates)
	end)

	it("the rules of a profile are those of the settings: good values pass, others are refused", function()
		truthy(C():Set("account.settings.heatmap.rows", false))
		truthy(C():Set("account.settings.heatmap.raidFrames", true))
		truthy(C():Set("account.settings.palette", "redgreen"))
		truthy(C():Set("account.settings.marks", "icons"))
		falsy(C():Set("account.settings.palette", "rainbow"))
		falsy(C():Set("account.settings.marks", "none"))
		falsy(C():Set("account.settings.heatmap.rows", 1))
		eq(select(2, C():Set("account.settings.heatmap", {})), "not a value")
		eq(C().rules["account.profiles.tank.alerts.cooldown"], C().rules["account.settings.alerts.cooldown"])
		truthy(C():Set("account.profiles.healer.alerts.cooldown", 12))
		falsy(C():Set("account.profiles.healer.alerts.cooldown", 40))
		falsy(C():Set("account.profiles.healer.monitor.warning", 90), "the gap holds in a profile too")
		eq(select(2, C():Set("account.profiles.healer", {})), "not a value")
		truthy(C():Set("char.profile.active", "tank"))
		truthy(C():Set("char.profile.role", "HEALER"))
		truthy(C():Set("char.profile.auto", false))
		falsy(C():Set("char.profile.active", "dps"))
		falsy(C():Set("char.profile.role", "NONE"))
		truthy(C():Set("char.profile.active", nil))
	end)

	it("bring wrong values back at load: a profile's to its preset, a damaged profile set aside", function()
		boot(function(M)
			M.saved = {
				AzerothThreatwardenDB = { schema = 7, settings = { palette = "x", marks = 3, heatmap = "y" },
					profiles = { tank = 5, healer = { monitor = { pinSelf = "x", warning = 90, danger = 92 },
						alerts = { cooldown = 99, extra = "kept" } } } },
				AzerothThreatwardenCharDB = { schema = 3, profile = { active = "dps", auto = "yes", role = "NONE" } },
			}
		end)
		eq(C():Get("account.settings.palette"), "standard")
		eq(C():Get("account.settings.marks"), "both")
		deepEq(C():Get("account.settings.heatmap"), { rows = true, raidFrames = false })
		deepEq(AzerothThreatwardenDB.profiles.tank, C().PRESETS.tank)
		local h = AzerothThreatwardenDB.profiles.healer
		eq(h.monitor.pinSelf, true, "the healer's preset, not the default of the setting")
		eq(h.monitor.warning, 82)
		eq(h.monitor.danger, 91)
		eq(h.alerts.cooldown, 8)
		eq(h.alerts.extra, "kept", "an unknown key stays")
		deepEq(AzerothThreatwardenDB.profiles.damager, C().PRESETS.damager, "a missing profile gets its preset")
		deepEq(AzerothThreatwardenCharDB.profile, { auto = true })
		local paths = {}
		for _, entry in ipairs(AzerothThreatwardenDB.corrupt) do paths[entry.path] = entry.kind end
		eq(paths["account.profiles.tank"], "number")
		eq(paths["account.settings.heatmap"], "string")
		contains(issues(), "account.profiles.healer.monitor: thresholds back to the preset")
		contains(issues(), "account.profiles.healer.alerts.cooldown: reset (above 30)")
		contains(issues(), "char.profile.active: reset (not an allowed value)")
	end)

	it("Reset settings leaves the profiles; the new settings go back to their defaults", function()
		truthy(C():Set("account.settings.palette", "blueyellow"))
		truthy(C():Set("account.settings.heatmap.rows", false))
		truthy(C():Set("account.profiles.tank.alerts.cooldown", 20))
		truthy(C():ResetSettings())
		eq(C():Get("account.settings.palette"), "standard")
		eq(C():Get("account.settings.heatmap.rows"), true)
		eq(C():Get("account.profiles.tank.alerts.cooldown"), 20)
		truthy(C():Set("account.settings.alerts.cooldown", 15))
		truthy(C():ResetSettings({ ["account.settings.alerts.cooldown"] = true }))
		eq(C():Get("account.settings.alerts.cooldown"), 15, "a path to keep stays")
	end)

	it("are read-only in data of a newer schema", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 10, profiles = { tank = { monitor = { warning = 60 } } } },
				AzerothThreatwardenCharDB = { schema = 4, profile = { active = "tank" } } }
		end)
		truthy(C():IsReadOnly("account"))
		truthy(C():IsReadOnly("char"))
		eq(select(2, C():Set("char.profile.active", "healer")), "read-only")
		eq(select(2, C():SetProfileValues("tank", { ["alerts.cooldown"] = 10 })), "read-only")
		eq(AzerothThreatwardenDB.profiles.tank.monitor.warning, 60)
		isNil(AzerothThreatwardenDB.profiles.healer)
	end)
end)

describe("account schema 8: the end-of-fight notice is on (M8.4b, SPEC-02 §3.12, SPEC-09 Q32)", function()
	local P = "account.settings.recording.notice"
	local function saved(schema, recording)
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = schema, settings = { recording = recording } } } end)
	end

	it("is on for a new installation", function()
		eq(C().SCHEMAS.account, 9)
		eq(C():Get(P), true)
		eq(C().RECORDING_DEFAULTS.notice, true)
	end)

	it("turns the saved old default on once, from every earlier schema, keeping the rest", function()
		for _, schema in ipairs({ 4, 6, 7 }) do
			saved(schema, { notice = false, rate = 4 })
			eq(AzerothThreatwardenDB.schema, 9)
			eq(C():Get(P), true, "from schema " .. schema)
			eq(C():Get("account.settings.recording.rate"), 4)
			eq(#C().issues, 0)
		end
		-- the player turns it off: it stays off
		truthy(C():Set(P, false))
		Mock.Reload()
		eq(C():Get(P), false)
		Mock.Relog(3600)
		eq(C():Get(P), false)
	end)

	it("gives it on to data without the setting", function()
		saved(3, nil)
		eq(C():Get(P), true)
	end)

	it("keeps a notice the player had turned on", function()
		saved(7, { notice = true })
		eq(C():Get(P), true)
	end)

	it("step 8 is idempotent and leaves odd data to the rules", function()
		local data = { schema = 7, settings = { recording = { notice = false } } }
		truthy(C().Migrate("account", data, 7, 8))
		eq(data.schema, 8)
		local twice = C().Copy(data)
		C().migrations.account[8](twice)
		deepEq(twice, data)
		for _, odd in ipairs({ {}, { settings = "x" }, { settings = { recording = 3 } },
			{ settings = { recording = { notice = "yes" } } } }) do
			local before = C().Copy(odd)
			truthy(C().Migrate("account", odd, 7, 8))
			before.schema = 8
			deepEq(odd, before)
		end
		saved(7, { notice = "yes" })
		eq(C():Get(P), true, "a damaged value goes back to the default")
	end)

	it("never rewrites data of a newer schema", function()
		saved(10, { notice = false })
		truthy(C():IsReadOnly("account"))
		eq(AzerothThreatwardenDB.settings.recording.notice, false)
		eq(C():Get(P), false)
	end)
end)

describe("the window's Auto height (M8.4b, SPEC-02 §3.12)", function()
	it("is added to a character of schema 3 without it, and put on again by Reset window", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenCharDB = { schema = 3, ui = { scale = 1.5, size = { compact = { w = 360, h = 300 } } } } }
		end)
		eq(C():Get("char.ui.autoHeight"), true)
		eq(C():Get("char.ui.maxRows"), 10)
		eq(C():Get("char.ui.scale"), 1.5)
		deepEq(C():Get("char.ui.size.compact"), { w = 360, h = 300 })
		truthy(C():Set("char.ui.autoHeight", false))
		truthy(C():Set("char.ui.maxRows", 15))
		truthy(C():ResetWindow())
		eq(C():Get("char.ui.autoHeight"), true)
		eq(C():Get("char.ui.maxRows"), 15, "a preference, as the lock")
	end)
end)

describe("the mob window's keys (M11.1b, SPEC-02 §3.14)", function()
	local function ui() return AzerothThreatwardenCharDB.ui end
	local function load(mobs)
		boot(function(M)
			M.saved = { AzerothThreatwardenCharDB = { schema = 3, ui = { shown = false, locked = true, mobs = mobs } } }
		end)
	end

	it("are added to a character of schema 3 without them, with no new schema and no choice touched", function()
		load(nil)
		eq(AzerothThreatwardenCharDB.schema, 3)
		deepEq(ui().mobs, { window = false, shown = false, autoHeight = true })
		eq(ui().shown, false)
		eq(ui().locked, true)
		eq(#C().issues, 0)
	end)

	it("keeps what is saved, adding only what is missing", function()
		load({ window = true, size = { w = 320, h = 200 } })
		deepEq(ui().mobs, { window = true, shown = false, autoHeight = true, size = { w = 320, h = 200 } })
		eq(#C().issues, 0)
	end)

	it("puts a damaged value back to its default", function()
		load({ window = "yes", autoHeight = 3, pos = { point = "NOWHERE" } })
		eq(C():Get("char.ui.mobs.window"), false)
		eq(C():Get("char.ui.mobs.autoHeight"), true)
		isNil(C():Get("char.ui.mobs.pos"))
		eq(#C().issues, 3)
	end)

	it("replaces a damaged table, kept under corrupt", function()
		load("nothing")
		deepEq(ui().mobs, { window = false, shown = false, autoHeight = true })
		eq(#AzerothThreatwardenDB.corrupt, 1)
		eq(AzerothThreatwardenDB.corrupt[1].path, "char.ui.mobs")
	end)

	it("are written through Config and left by Reset settings; Reset window keeps whether there is a window", function()
		truthy(C():Set("char.ui.mobs.window", true))
		truthy(C():Set("char.ui.mobs.autoHeight", false))
		truthy(C():Set("char.ui.mobs.pos", { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 1, y = 900 }))
		truthy(C():ResetSettings())
		eq(C():Get("char.ui.mobs.window"), true)
		truthy(C():ResetWindow())
		eq(C():Get("char.ui.mobs.window"), true)
		eq(C():Get("char.ui.mobs.autoHeight"), true)
		isNil(C():Get("char.ui.mobs.pos"))
	end)
end)

describe("account schema 9: zero-clutter (M9.2, SPEC-02 §3.13, SPEC-03 ZC-06)", function()
	local V = "account.settings.view."

	-- The settings of a player of v1.0.0 (schema 8) or v0.8.0 (schema 7), many of them their own.
	local function player(show)
		return { theme = "aurora", language = "itIT",
			monitor = { warning = 70, danger = 85, rate = 4, maxUnits = 20, show = show, sort = "absolute", pinSelf = true,
				followTargetOfTarget = false },
			alerts = { enabled = true, window = false, visual = true, sound = true, cooldown = 12, others = "always",
				pet = false, onlyTarget = false },
			mobs = { enabled = false, max = 5, nameplates = true },
			recording = { enabled = true, when = "always", rate = 2, maxSessions = 30, maxKB = 4096, notice = true },
			heatmap = { rows = false, raidFrames = true }, palette = "redgreen", marks = "text" }
	end
	local function profilesOf(warning)
		local out = {}
		for _, id in ipairs({ "tank", "healer", "damager" }) do
			out[id] = { monitor = { warning = warning, danger = 95, sort = "risk", pinSelf = false },
				alerts = { enabled = false, window = true, visual = false, sound = true, cooldown = 5, others = "never",
					pet = true, onlyTarget = true },
				coach = { enabled = false }, mobs = { enabled = true }, heatmap = { rows = true, raidFrames = false } }
		end
		return out
	end

	it("gives a new installation the keys with their defaults, the one place of Q43", function()
		eq(C().SCHEMAS.account, 9)
		deepEq(C().SHOW_MODES, { "auto", "always", "manual", "combat" })
		deepEq(C().VIEW_PARTS, { "auto", "always" })
		deepEq(C().VIEW_DEFAULTS, { minimal = true, focus = "auto", strip = "auto" })
		eq(C():Get("account.settings.monitor.show"), "auto", "Q13 unchanged")
		eq(C():Get("account.settings.monitor.hideDelay"), 10)
		deepEq(C():Get("account.settings.view"), { minimal = true, focus = "auto", strip = "auto" })
		for _, id in ipairs(C().PROFILE_IDS) do
			deepEq(AzerothThreatwardenDB.profiles[id].view, { focus = "auto", strip = "auto" }, id)
			isNil(AzerothThreatwardenDB.profiles[id].view.minimal, "the minimal view is not in the profiles")
			isNil(AzerothThreatwardenDB.profiles[id].monitor.hideDelay)
		end
		eq(#C().issues, 0)
	end)

	for _, from in ipairs({ 8, 7 }) do
		for _, show in ipairs({ "auto", "always", "manual" }) do
			it("an upgrade from schema " .. from .. " with show " .. show .. " keeps every saved choice", function()
				local profiles = from == 8 and profilesOf(60) or nil
				boot(function(M)
					M.saved = { AzerothThreatwardenDB = { schema = from, settings = player(show), profiles = profiles } }
				end)
				eq(AzerothThreatwardenDB.schema, 9)
				eq(C().found.account, from)
				local mine = player(show)
				for group, values in pairs(mine) do
					if type(values) == "table" then
						for key, value in pairs(values) do eq(C():Get("account.settings." .. group .. "." .. key), value, group .. "." .. key) end
					else
						eq(C():Get("account.settings." .. group), values, group)
					end
				end
				eq(C():Get("account.settings.monitor.show"), show, "never rewritten (the lesson of Q32)")
				eq(C():Get("account.settings.monitor.hideDelay"), 10)
				deepEq(C():Get("account.settings.view"), { minimal = true, focus = "auto", strip = "auto" })
				for _, id in ipairs(C().PROFILE_IDS) do
					local p = AzerothThreatwardenDB.profiles[id]
					deepEq(p.view, { focus = "auto", strip = "auto" }, id)
					if from == 8 then
						eq(p.monitor.warning, 60, "the saved profile stays")
						eq(p.alerts.others, "never")
					end
				end
				eq(#C().issues, 0, issues())
				falsy(C():IsReadOnly())
			end)
		end
	end

	it("keeps a saved player's choice of the new keys, and puts a wrong one back to its default (DAT-22)", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { monitor = { show = "combat", hideDelay = 0 },
				view = { minimal = false, focus = "always", strip = "always" } } } }
		end)
		eq(C():Get("account.settings.monitor.show"), "combat")
		eq(C():Get("account.settings.monitor.hideDelay"), 0)
		deepEq(C():Get("account.settings.view"), { minimal = false, focus = "always", strip = "always" })
		for _, bad in ipairs({ -1, 61, 2.5, "10" }) do
			boot(function(M)
				M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { monitor = { hideDelay = bad },
					view = { minimal = "yes", focus = "never", strip = 3 } } } }
			end)
			eq(C():Get("account.settings.monitor.hideDelay"), 10, tostring(bad))
			deepEq(C():Get("account.settings.view"), { minimal = true, focus = "auto", strip = "auto" })
			contains(issues(), "account.settings.monitor.hideDelay: reset")
		end
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { view = "x" } } } end)
		deepEq(C():Get("account.settings.view"), { minimal = true, focus = "auto", strip = "auto" })
		eq(C().db.account.corrupt[1].path, "account.settings.view")
	end)

	it("accepts the new values with Set and refuses the others", function()
		truthy(C():Set("account.settings.monitor.show", "combat"))
		truthy(C():Set("account.settings.monitor.hideDelay", 0))
		truthy(C():Set("account.settings.monitor.hideDelay", 60))
		falsy(C():Set("account.settings.monitor.hideDelay", 61))
		falsy(C():Set("account.settings.monitor.hideDelay", 1.5))
		falsy(C():Set("account.settings.monitor.show", "never"))
		truthy(C():Set(V .. "focus", "always"))
		falsy(C():Set(V .. "focus", "never"))
		falsy(C():Set(V .. "minimal", "yes"))
		truthy(C():Set(V .. "minimal", false))
		falsy(C():Set("account.settings.view", {}), "a container")
		eq(C().rules["account.profiles.healer.view.focus"], C().rules[V .. "focus"], "one rule for both paths")
	end)

	it("step 9 changes no value, is idempotent and leaves odd data to the rules", function()
		for _, data in ipairs({ { schema = 8, settings = player("manual"), profiles = profilesOf(70) }, {},
			{ settings = "x" }, { settings = { monitor = 3, view = "y" } }, { profiles = "z" } }) do
			local before = C().Copy(data)
			truthy(C().Migrate("account", data, 8, 9))
			before.schema = 9
			deepEq(data, before)
		end
	end)

	it("comes back with Reset settings", function()
		truthy(C():Set("account.settings.monitor.show", "combat"))
		truthy(C():Set("account.settings.monitor.hideDelay", 30))
		truthy(C():Set(V .. "minimal", false))
		truthy(C():ResetSettings())
		eq(C():Get("account.settings.monitor.show"), "auto")
		eq(C():Get("account.settings.monitor.hideDelay"), 10)
		eq(C():Get(V .. "minimal"), true)
	end)

	it("a newer schema keeps In combat only as it is (what v1.0.0 would do with schema 9)", function()
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 10, settings = { monitor = { show = "future" } } } } end)
		truthy(C():IsReadOnly("account"))
		eq(AzerothThreatwardenDB.settings.monitor.show, "future", "never written")
	end)
end)

describe("the keys of the role signals (M12.2, SPEC-02 §3.16, SPEC-04 §8.8)", function()
	local P = "account.settings.signals."
	local ON = { otherMob = true, spread = true, drop = true }

	-- The settings of a player of v0.11.0 (schema 9) or v1.0.0 (schema 8), many of them their own.
	local function player(from)
		local out = { theme = "warden", language = "itIT",
			monitor = { warning = 75, danger = 88, rate = 6, maxUnits = 25, show = "always", sort = "risk", pinSelf = true,
				followTargetOfTarget = false },
			alerts = { enabled = false, window = true, visual = false, sound = true, cooldown = 15, others = "never",
				pet = false, onlyTarget = false },
			coach = { enabled = false }, mobs = { enabled = false, max = 4, nameplates = false },
			recording = { enabled = false, when = "instance", rate = 3, maxSessions = 40, maxKB = 1024, notice = true },
			heatmap = { rows = false, raidFrames = true }, palette = "blueyellow", marks = "icons" }
		if from == 9 then
			out.monitor.hideDelay = 25
			out.view = { minimal = false, focus = "always", strip = "always" }
		end
		return out
	end
	local function profilesOf(from)
		local out = {}
		for _, id in ipairs({ "tank", "healer", "damager" }) do
			out[id] = { monitor = { warning = 66, danger = 90, sort = "change", pinSelf = true },
				alerts = { enabled = false, window = false, visual = true, sound = true, cooldown = 4, others = "always",
					pet = false, onlyTarget = false },
				coach = { enabled = false }, mobs = { enabled = false }, heatmap = { rows = false, raidFrames = true } }
			if from == 9 then out[id].view = { focus = "always", strip = "auto" } end
		end
		return out
	end

	it("give a new installation the three keys on, the one place of their defaults, with no new schema", function()
		eq(C().SCHEMAS.account, 9, "no new schema (Q54)")
		eq(C().SCHEMAS.char, 3)
		deepEq(C().SIGNALS_DEFAULTS, ON)
		deepEq(C():Get("account.settings.signals"), ON)
		for _, key in ipairs({ "signals.otherMob", "signals.spread", "signals.drop" }) do
			local found = false
			for _, k in ipairs(C().PROFILE_KEYS) do if k == key then found = true end end
			truthy(found, key)
		end
		local group = false
		for _, g in ipairs(C().PROFILE_GROUPS) do if g == "signals" then group = true end end
		truthy(group)
		for _, id in ipairs(C().PROFILE_IDS) do
			deepEq(C().PRESETS[id].signals, ON, id)
			deepEq(AzerothThreatwardenDB.profiles[id].signals, ON, id)
		end
		eq(#C().issues, 0)
	end)

	for _, from in ipairs({ 9, 8 }) do
		it("are added to data of schema " .. from .. ", every saved choice kept", function()
			boot(function(M)
				M.saved = { AzerothThreatwardenDB = { schema = from, settings = player(from), profiles = profilesOf(from) } }
			end)
			eq(AzerothThreatwardenDB.schema, 9)
			eq(C().found.account, from)
			for group, values in pairs(player(from)) do
				if type(values) == "table" then
					for key, value in pairs(values) do eq(C():Get("account.settings." .. group .. "." .. key), value, group .. "." .. key) end
				else
					eq(C():Get("account.settings." .. group), values, group)
				end
			end
			deepEq(C():Get("account.settings.signals"), ON)
			local saved = profilesOf(from)
			for _, id in ipairs(C().PROFILE_IDS) do
				local p = AzerothThreatwardenDB.profiles[id]
				deepEq(p.signals, ON, id)
				for group, values in pairs(saved[id]) do
					for key, value in pairs(values) do eq(p[group][key], value, id .. "." .. group .. "." .. key) end
				end
			end
			eq(#C().issues, 0, issues())
			falsy(C():IsReadOnly())
			-- idempotent: a second load changes nothing
			local first = C().Copy(AzerothThreatwardenDB)
			Mock.Reload()
			deepEq(AzerothThreatwardenDB, first)
		end)
	end

	it("keep a saved choice and put a wrong value back to its default (in a profile to its preset)", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { signals = { otherMob = false, spread = "yes", drop = 0 } },
				profiles = { healer = { signals = { spread = false, drop = "no" } } } } }
		end)
		deepEq(C():Get("account.settings.signals"), { otherMob = false, spread = true, drop = true })
		contains(issues(), P .. "spread: reset")
		contains(issues(), P .. "drop: reset")
		deepEq(AzerothThreatwardenDB.profiles.healer.signals, { otherMob = true, spread = false, drop = true })
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { signals = "x" } } } end)
		deepEq(C():Get("account.settings.signals"), ON)
		eq(C().db.account.corrupt[1].path, "account.settings.signals")
	end)

	it("are written through Config, one rule for the settings and the profiles, and come back with Reset settings", function()
		truthy(C():Set(P .. "drop", false))
		falsy(C():Set(P .. "drop", "off"))
		falsy(C():Set("account.settings.signals", {}), "a container")
		eq(C().rules["account.profiles.tank.signals.drop"], C().rules[P .. "drop"])
		truthy(C():ResetSettings())
		eq(C():Get(P .. "drop"), true)
	end)

	it("are written with the rolesignals switch off, and data of a newer schema stays as it is", function()
		boot(function(M) M.features = { rolesignals = false, profiles = false } end)
		deepEq(C():Get("account.settings.signals"), ON)
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 10, settings = { signals = { drop = "future" } } } } end)
		truthy(C():IsReadOnly("account"))
		eq(AzerothThreatwardenDB.settings.signals.drop, "future", "never written")
	end)
end)

describe("the keys of Plateswarden (M14.7, SPEC-10 §10)", function()
	local ON = { enabled = true, cast = true, scale = 1, level = true, riskColour = false, compact = false,
		advice = true, callIcons = true, callIconsWindow = true, vigilMark = false }
	local P = "account.settings.plates."
	local function C() return AzerothThreatwarden.Config end

	it("are there with their defaults, outside the role profiles", function()
		deepEq(C().PLATES_DEFAULTS, ON)
		deepEq(C():Get("account.settings.plates"), ON)
		for _, key in ipairs(C().PROFILE_KEYS) do falsy(key:find("^plates"), key) end
	end)

	it("are written when saved data has none, once, and keep what the player chose", function()
		AzerothThreatwardenDB.settings.plates = nil
		Mock.Reload()
		deepEq(C():Get("account.settings.plates"), ON)
		truthy(C():Set(P .. "scale", 0.8))
		Mock.Reload()
		eq(C():Get(P .. "scale"), 0.8)
		eq(C():Get(P .. "cast"), true)
	end)

	it("keep the two switches of the threat on the plates (M15.4), yes or no only", function()
		eq(C().SCHEMAS.account, 9, "no new schema")
		for _, key in ipairs({ "riskColour", "compact" }) do
			falsy(C():Set(P .. key, 1), key)
			truthy(C():Set(P .. key, true), key)
			Mock.Reload()
			eq(C():Get(P .. key), true, key)
		end
	end)

	it("keep the mark of the nearest aggro risk (M21.6), off by default, yes or no only", function()
		eq(C().SCHEMAS.account, 9, "no new schema")
		eq(C():Get(P .. "vigilMark"), false)
		falsy(C():Set(P .. "vigilMark", 1))
		truthy(C():Set(P .. "vigilMark", true))
		Mock.Reload()
		eq(C():Get(P .. "vigilMark"), true)
	end)

	it("keep the advice above the name (M15.5), on by default, yes or no only", function()
		eq(C():Get(P .. "advice"), true)
		falsy(C():Set(P .. "advice", 1))
		truthy(C():Set(P .. "advice", false))
		Mock.Reload()
		eq(C():Get(P .. "advice"), false)
	end)

	it("keep the two call icons (M18.6), on by default, yes or no only, with no new schema", function()
		eq(C().SCHEMAS.account, 9)
		for _, key in ipairs({ "callIcons", "callIconsWindow" }) do
			eq(C():Get(P .. key), true, key)
			falsy(C():Set(P .. key, 1), key)
			truthy(C():Set(P .. key, false), key)
			Mock.Reload()
			eq(C():Get(P .. key), false, key)
		end
		truthy(C():ResetSettings())
		eq(C():Get(P .. "callIcons"), true)
		eq(C():Get(P .. "callIconsWindow"), true)
	end)

	it("add the call icons to saved data without them, the other choices kept", function()
		AzerothThreatwardenDB.settings.plates = { scale = 1.25 }
		Mock.Reload()
		eq(C():Get(P .. "scale"), 1.25)
		eq(C():Get(P .. "callIcons"), true)
		eq(C():Get(P .. "callIconsWindow"), true)
		eq(#C().issues, 0)
	end)

	it("refuse a scale out of 50-200 %, a word, the size that no longer exists and a switch that is not a yes or no", function()
		for _, bad in ipairs({ 0.45, 2.05, "1", "large", true }) do falsy(C():Set(P .. "scale", bad), tostring(bad)) end
		falsy(C():Set(P .. "size", "huge"))
		falsy(C():Set(P .. "size", "large"))
		falsy(C():Set(P .. "level", "yes"))
		eq(C():Get(P .. "scale"), 1)
		isNil(C():Get(P .. "size"))
	end)

	it("round the scale to 5 % like the window's, and bring a saved one that is none back to 100 %", function()
		truthy(C():Set(P .. "scale", 0.83))
		near(C():Get(P .. "scale"), 0.85, 1e-9)
		truthy(C():Set(P .. "scale", 1.99))
		near(C():Get(P .. "scale"), 2, 1e-9)
		truthy(C():Set(P .. "scale", 0.5))
		eq(C():Get(P .. "scale"), 0.5)
		AzerothThreatwardenDB.settings.plates.scale = 0.52
		Mock.Reload()
		near(C():Get(P .. "scale"), 0.5, 1e-9)
		AzerothThreatwardenDB.settings.plates.scale = 5
		Mock.Reload()
		eq(C():Get(P .. "scale"), 1)
		truthy(#C().issues >= 1, "listed")
	end)

	describe("turn the size of v0.23 into a scale (SPEC-02 §3.2)", function()
		local OLD = { small = 0.8, medium = 1, large = 1.25 }
		local function saved(plates, profiles)
			boot(function(M)
				M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { theme = "warden", plates = plates },
					profiles = profiles } }
			end)
		end

		it("from each of the three words, the other choices kept, and `size` gone", function()
			for word, scale in pairs(OLD) do
				saved({ enabled = false, size = word, level = false })
				eq(C():Get(P .. "scale"), scale, word)
				isNil(C():Get(P .. "size"), word)
				isNil(AzerothThreatwardenDB.settings.plates.size, word)
				eq(C():Get(P .. "enabled"), false)
				eq(C():Get(P .. "level"), false)
				eq(C():Get("account.settings.theme"), "warden")
				eq(AzerothThreatwardenDB.schema, 9, "no new schema")
				eq(#C().issues, 0, word)
			end
		end)

		it("in every profile that holds a plates table, and nowhere else", function()
			saved({ size = "large" }, {
				tank = { plates = { size = "small", cast = false } },
				healer = { plates = { size = "medium" } },
				damager = { monitor = { warning = 82, danger = 91 } },
			})
			local p = AzerothThreatwardenDB.profiles
			eq(p.tank.plates.scale, 0.8); isNil(p.tank.plates.size); eq(p.tank.plates.cast, false)
			eq(p.healer.plates.scale, 1); isNil(p.healer.plates.size)
			isNil(p.damager.plates)
			eq(C():Get(P .. "scale"), 1.25)
		end)

		it("once: a second load finds nothing to do, and a scale already chosen is kept", function()
			saved({ size = "small", scale = 1.5 })
			eq(C():Get(P .. "scale"), 1.5)
			isNil(C():Get(P .. "size"))
			local first = C().Copy(AzerothThreatwardenDB)
			Mock.Reload()
			deepEq(AzerothThreatwardenDB, first)
			saved({ size = "large" })
			local again = C().Copy(AzerothThreatwardenDB)
			Mock.Reload()
			deepEq(AzerothThreatwardenDB, again)
			eq(C():Get(P .. "scale"), 1.25)
		end)

		it("a word that is none of the three is set aside, the scale is 100 % and the rest is kept", function()
			for _, bad in ipairs({ "huge", 7, true, {} }) do
				saved({ size = bad, cast = false })
				eq(C():Get(P .. "scale"), 1)
				isNil(C():Get(P .. "size"))
				eq(C():Get(P .. "cast"), false)
				local entry = C().db.account.corrupt[#C().db.account.corrupt]
				eq(entry.path, "account.settings.plates.size")
				eq(entry.kind, type(bad))
				eq(#C().issues, 1)
			end
		end)

		it("data of a newer schema is not rewritten and still reads in the new shape", function()
			boot(function(M)
				M.saved = { AzerothThreatwardenDB = { schema = 10, settings = { plates = { size = "large" } } } }
			end)
			truthy(C():IsReadOnly("account"))
			eq(AzerothThreatwardenDB.settings.plates.size, "large", "never written")
			eq(C():Get(P .. "scale"), 1.25)
		end)
	end)
end)

describe("the keys of class-aware advice (M16.5, SPEC-02 §3.19, SPEC-04 §9.7)", function()
	local P = "account.settings.advice."
	local ON = { enabled = true, drop = true, lower = true, taunt = true, protect = true }

	it("give a new installation the five keys on, in the settings and the three presets, with no new schema", function()
		eq(C().SCHEMAS.account, 9)
		eq(C().SCHEMAS.char, 3)
		deepEq(C().ADVICE_DEFAULTS, ON)
		deepEq(C():Get("account.settings.advice"), ON)
		for key in pairs(ON) do truthy(C().PROFILE_PATHS[P .. key], key) end
		for _, id in ipairs(C().PROFILE_IDS) do
			deepEq(C().PRESETS[id].advice, ON, id)
			deepEq(AzerothThreatwardenDB.profiles[id].advice, ON, id)
		end
		eq(#C().issues, 0)
	end)

	it("are added to data of the schema in force without them, every saved choice kept, once", function()
		local profiles = {}
		for _, id in ipairs({ "tank", "healer", "damager" }) do
			profiles[id] = C().Copy(C().PRESETS[id])
			profiles[id].advice = nil
			profiles[id].coach.enabled = false
		end
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 9, profiles = profiles,
				settings = { theme = "warden", signals = { drop = false }, coach = { enabled = false } } } }
		end)
		deepEq(C():Get("account.settings.advice"), ON)
		eq(C():Get("account.settings.theme"), "warden")
		eq(C():Get("account.settings.signals.drop"), false)
		eq(C():Get("account.settings.coach.enabled"), false)
		for _, id in ipairs(C().PROFILE_IDS) do
			deepEq(AzerothThreatwardenDB.profiles[id].advice, ON, id)
			eq(AzerothThreatwardenDB.profiles[id].coach.enabled, false, id)
		end
		eq(#C().issues, 0)
		local first = C().Copy(AzerothThreatwardenDB)
		Mock.Reload()
		deepEq(AzerothThreatwardenDB, first)
	end)

	it("keep a saved choice, reset a wrong value and set aside a table that is none", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { advice = { drop = false, lower = "no" } },
				profiles = { tank = { advice = { taunt = false, protect = 1 } } } } }
		end)
		eq(C():Get(P .. "drop"), false)
		eq(C():Get(P .. "lower"), true)
		eq(AzerothThreatwardenDB.profiles.tank.advice.taunt, false)
		eq(AzerothThreatwardenDB.profiles.tank.advice.protect, true)
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { advice = "x" } } } end)
		deepEq(C():Get("account.settings.advice"), ON)
		eq(C().db.account.corrupt[1].path, "account.settings.advice")
	end)

	it("survive a reload, come back with Reset settings and are written with the classadvice switch off", function()
		eq(Mock.ns.Features.On("classadvice"), false)
		truthy(C():Set(P .. "taunt", false))
		falsy(C():Set("account.settings.advice", {}), "a container")
		Mock.Reload()
		eq(C():Get(P .. "taunt"), false)
		truthy(C():ResetSettings())
		eq(C():Get(P .. "taunt"), true)
	end)
end)

describe("the keys of tactical advice (M17.5, SPEC-02 §3.20, SPEC-04 §10.7)", function()
	local P = "account.settings.tactics."
	local ON = { enabled = true, interrupt = true, control = true, weaken = true, strip = true, toTank = true }

	it("give a new installation the six keys on, in the settings and the three presets, with no new schema", function()
		eq(C().SCHEMAS.account, 9)
		deepEq(C().TACTICS_DEFAULTS, ON)
		deepEq(C():Get("account.settings.tactics"), ON)
		for key in pairs(ON) do truthy(C().PROFILE_PATHS[P .. key], key) end
		for _, id in ipairs(C().PROFILE_IDS) do
			deepEq(C().PRESETS[id].tactics, ON, id)
			deepEq(AzerothThreatwardenDB.profiles[id].tactics, ON, id)
		end
		eq(#C().issues, 0)
	end)

	it("are added to data of the schema in force without them, every saved choice kept, once", function()
		local profiles = {}
		for _, id in ipairs({ "tank", "healer", "damager" }) do
			profiles[id] = C().Copy(C().PRESETS[id])
			profiles[id].tactics = nil
			profiles[id].advice.drop = false
		end
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 9, profiles = profiles,
				settings = { theme = "warden", advice = { drop = false } } } }
		end)
		deepEq(C():Get("account.settings.tactics"), ON)
		eq(C():Get("account.settings.theme"), "warden")
		eq(C():Get("account.settings.advice.drop"), false)
		for _, id in ipairs(C().PROFILE_IDS) do
			deepEq(AzerothThreatwardenDB.profiles[id].tactics, ON, id)
			eq(AzerothThreatwardenDB.profiles[id].advice.drop, false, id)
		end
		eq(#C().issues, 0)
		local first = C().Copy(AzerothThreatwardenDB)
		Mock.Reload()
		deepEq(AzerothThreatwardenDB, first)
	end)

	it("keep a saved choice, reset a wrong value and set aside a table that is none", function()
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { tactics = { interrupt = false, control = "no" } },
				profiles = { tank = { tactics = { weaken = false, strip = 1 } } } } }
		end)
		eq(C():Get(P .. "interrupt"), false)
		eq(C():Get(P .. "control"), true)
		eq(AzerothThreatwardenDB.profiles.tank.tactics.weaken, false)
		eq(AzerothThreatwardenDB.profiles.tank.tactics.strip, true)
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { tactics = "x" } } } end)
		deepEq(C():Get("account.settings.tactics"), ON)
		eq(C().db.account.corrupt[1].path, "account.settings.tactics")
	end)

	it("survive a reload, come back with Reset settings and are written with the tactics switch off", function()
		eq(Mock.ns.Features.On("tactics"), false)
		truthy(C():Set(P .. "toTank", false))
		falsy(C():Set("account.settings.tactics", {}), "a container")
		falsy(C():Set(P .. "strip", 1), "a number")
		Mock.Reload()
		eq(C():Get(P .. "toTank"), false)
		truthy(C():ResetSettings())
		eq(C():Get(P .. "toTank"), true)
	end)
end)

describe("the place of Vigilwarden's panel (M21.5, SPEC-02 §3.22)", function()
	local PATH = "char.ui.vigil.pos"
	local POS = { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 10, y = 500 }

	it("is nil until moved, kept when valid, dropped when not, and /atw reset takes it away", function()
		isNil(C():Get(PATH))
		truthy(C():Set(PATH, POS))
		Mock.Reload()
		deepEq(C():Get(PATH), POS)
		falsy(C():Set(PATH, { point = "NOWHERE" }))
		boot(function(M)
			M.saved = { AzerothThreatwardenCharDB = { schema = 3, ui = { vigil = { pos = "left" } } } }
		end)
		isNil(C():Get(PATH))
		truthy(C():Set(PATH, POS))
		truthy(C():ResetWindow())
		isNil(C():Get(PATH))
	end)
end)

describe("the keys of Vigilwarden (M20.3, SPEC-02 §3.21; M21.4, §3.22)", function()
	local ALL = "account.settings.vigil"
	local P = ALL .. "."
	local ON = { enabled = true, explain = { enabled = true },
		cursor = { enabled = false, x = 16, y = -16, size = 12, opacity = 90 }, flash = { enabled = false },
		proximity = { enabled = false, solo = false, offset = 0, sound = false, ghost = true },
		rest = { enabled = true, inns = false }, click = { enabled = true }, direction = { enabled = false, y = -180 },
		group = { enabled = false, dps = false, place = "bar" }, pool = { enabled = false, size = "medium" } }
	local function saved(account) boot(function(M) M.saved = { AzerothThreatwardenDB = account } end) end

	it("give a new installation every key, with its switch off, outside the role profiles, with no new schema", function()
		boot(function(M) M.features = { vigilwarden = false } end)
		eq(Mock.ns.Features.On("vigilwarden"), false)
		eq(C().SCHEMAS.account, 9)
		deepEq(C().VIGIL_DEFAULTS, ON)
		deepEq(C():Get(ALL), ON)
		for _, key in ipairs(C().PROFILE_KEYS) do falsy(key:find("^vigil"), key) end
		eq(#C().issues, 0)
	end)

	it("are copies: a change touches neither VIGIL_DEFAULTS nor the defaults, at any depth", function()
		truthy(C():Set(P .. "cursor.x", 40))
		truthy(C():Set(P .. "flash.enabled", true))
		deepEq(C().VIGIL_DEFAULTS, ON)
		deepEq(C().defaults.account.settings.vigil, ON)
		falsy(C().defaults.account.settings.vigil.cursor == C().VIGIL_DEFAULTS.cursor)
		falsy(AzerothThreatwardenDB.settings.vigil.cursor == C().defaults.account.settings.vigil.cursor)
		truthy(C():ResetSettings())
		deepEq(C():Get(ALL), ON)
	end)

	it("are added to data of schemas 9 and 8 without them, every saved choice kept, once", function()
		for _, schema in ipairs({ 9, 8 }) do
			saved({ schema = schema, settings = { theme = "warden", plates = { scale = 1.25 }, coach = { enabled = false } } })
			deepEq(C():Get(ALL), ON, "schema " .. schema)
			eq(C():Get("account.settings.theme"), "warden")
			eq(C():Get("account.settings.plates.scale"), 1.25)
			eq(C():Get("account.settings.coach.enabled"), false)
			eq(#C().issues, 0)
			local first = C().Copy(AzerothThreatwardenDB)
			Mock.Reload()
			deepEq(AzerothThreatwardenDB, first)
		end
	end)

	it("complete a part saved without some of its keys, and keep the keys they do not know", function()
		saved({ schema = 9, settings = { vigil = { cursor = { enabled = true, y = 30 }, later = { enabled = true } } } })
		deepEq(C():Get(P .. "cursor"), { enabled = true, x = 16, y = 30, size = 12, opacity = 90 })
		deepEq(AzerothThreatwardenDB.settings.vigil.later, { enabled = true })
		eq(#C().issues, 0)
	end)

	it("go back to the default when out of range or of another type, one by one", function()
		saved({ schema = 9, settings = { vigil = { enabled = "yes", explain = { enabled = 1 },
			cursor = { enabled = true, x = 101, y = -100.5, size = 7, opacity = "90" }, flash = { enabled = true },
			proximity = { enabled = true, solo = 1, offset = 11, sound = "on", ghost = false }, rest = { enabled = 0, inns = true },
			click = { enabled = "no" }, direction = { enabled = 1, y = -330 },
			group = { enabled = "yes", dps = 1, place = "left" } } } })
		deepEq(C():Get(ALL), { enabled = true, explain = { enabled = true },
			cursor = { enabled = true, x = 16, y = -16, size = 12, opacity = 90 }, flash = { enabled = true },
			proximity = { enabled = true, solo = false, offset = 0, sound = false, ghost = false },
			rest = { enabled = true, inns = true }, click = { enabled = true }, direction = { enabled = false, y = -180 },
			group = { enabled = false, dps = false, place = "bar" }, pool = ON.pool })
		eq(#C().issues, 16)
	end)

	it("set aside a table that is none, a part alone or all of them", function()
		saved({ schema = 9, settings = { vigil = { enabled = false, cursor = "x" } } })
		eq(C():Get(P .. "enabled"), false)
		deepEq(C():Get(P .. "cursor"), ON.cursor)
		eq(C().db.account.corrupt[1].path, P .. "cursor")
		saved({ schema = 9, settings = { vigil = 5 } })
		deepEq(C():Get(ALL), ON)
		eq(C().db.account.corrupt[1].path, ALL)
	end)

	it("accept the ends of their ranges and refuse what is outside, a fraction and a container", function()
		for key, range in pairs({ x = { -100, 100 }, y = { -100, 100 }, size = { 8, 24 }, opacity = { 30, 100 } }) do
			local path = P .. "cursor." .. key
			truthy(C():Set(path, range[1]), key)
			truthy(C():Set(path, range[2]), key)
			falsy(C():Set(path, range[1] - 1), key)
			falsy(C():Set(path, range[2] + 1), key)
			falsy(C():Set(path, range[1] + 0.5), key)
			eq(C():Get(path), range[2], key)
		end
		falsy(C():Set(P .. "enabled", 1))
		falsy(C():Set(ALL, {}), "a container")
		falsy(C():Set(P .. "cursor", {}), "a container")
		truthy(C():Set(P .. "direction.y", -320))
		truthy(C():Set(P .. "direction.y", -80))
		for _, bad in ipairs({ -321, -79, -100.5, "-180" }) do falsy(C():Set(P .. "direction.y", bad), tostring(bad)) end
		eq(C():Get(P .. "direction.y"), -80)
		falsy(C():Set(P .. "direction.enabled", 1))
		truthy(C():Set(P .. "direction.enabled", true))
		falsy(C():Set(P .. "direction", {}), "a container")
		truthy(C():Set(P .. "proximity.offset", -10))
		truthy(C():Set(P .. "proximity.offset", 10))
		for _, bad in ipairs({ -11, 11, 0.5, "1" }) do falsy(C():Set(P .. "proximity.offset", bad), tostring(bad)) end
		eq(C():Get(P .. "proximity.offset"), 10)
		for _, key in ipairs({ "proximity.enabled", "proximity.solo", "proximity.sound", "proximity.ghost", "rest.enabled", "rest.inns",
			"click.enabled" }) do
			local was = C():Get(P .. key)
			truthy(C():Set(P .. key, not was), key)
			eq(C():Get(P .. key), not was, key)
			falsy(C():Set(P .. key, 1), key)
		end
		for _, key in ipairs({ "proximity", "rest", "click" }) do falsy(C():Set(P .. key, {}), key .. ": a container") end
		truthy(C():ResetSettings())
		deepEq(C():Get(ALL), ON)
	end)

	it("are added to the data of v0.20.0, which have only the keys of M20", function()
		for _, schema in ipairs({ 9, 8 }) do
			saved({ schema = schema, settings = { vigil = { enabled = false, explain = { enabled = false },
				cursor = { enabled = true, x = 2, y = 4, size = 10, opacity = 50 }, flash = { enabled = true } } } })
			deepEq(C():Get(ALL), { enabled = false, explain = { enabled = false },
				cursor = { enabled = true, x = 2, y = 4, size = 10, opacity = 50 }, flash = { enabled = true },
				proximity = ON.proximity, rest = ON.rest, click = ON.click, direction = ON.direction, group = ON.group,
				pool = ON.pool }, "schema " .. schema)
			eq(#C().issues, 0)
		end
	end)

	it("survive a reload and the module unticked in the AddOns list", function()
		truthy(C():Set(P .. "explain.enabled", false))
		truthy(C():Set(P .. "cursor.size", 20))
		Mock.addons = { AzerothThreatwarden_Vigilwarden = false }
		Mock.Reload()
		eq(C():Get(P .. "explain.enabled"), false)
		eq(C():Get(P .. "cursor.size"), 20)
	end)
end)

describe("the colour of what is on (SPEC-02 §3.24, ADR 0032)", function()
	local function key() return C():Get("account.settings.activeColour") end

	it("is one of two, the theme's by default, and goes back with Reset settings", function()
		deepEq(C().ACTIVE_COLOURS, { "theme", "teal" })
		eq(key(), "theme")
		falsy(C():Set("account.settings.activeColour", "orange"))
		truthy(C():Set("account.settings.activeColour", "teal"))
		Mock.Reload()
		eq(key(), "teal")
		C():ResetSettings()
		eq(key(), "theme")
	end)

	it("comes with no new schema: added to saved data without it, put back when it is wrong", function()
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { theme = "aurora" } } } end)
		eq(key(), "theme")
		eq(C():Get("account.settings.theme"), "aurora")
		eq(AzerothThreatwardenDB.schema, 9)
		eq(#C().issues, 0)
		boot(function(M) M.saved = { AzerothThreatwardenDB = { schema = 9, settings = { activeColour = 3 } } } end)
		eq(key(), "theme")
	end)
end)

describe("the keys of the crowd control announcement (M24.3, SPEC-02 §3.25)", function()
	local ALL = "account.settings.announce"
	local ON = { enabled = false, channel = "group" }
	local function saved(account) boot(function(M) M.saved = { AzerothThreatwardenDB = account } end) end

	it("give a new installation both keys, off, with the switch off too, with no new schema", function()
		boot(function(M) M.features = { ccannounce = false } end)
		eq(Mock.ns.Features.On("ccannounce"), false)
		eq(C().SCHEMAS.account, 9)
		deepEq(C().ANNOUNCE_DEFAULTS, ON)
		deepEq(C():Get(ALL), ON)
		eq(#C().issues, 0)
	end)

	it("are in no role profile: a change of role never starts writing to others", function()
		for _, key in ipairs(C().PROFILE_KEYS) do falsy(key:find("^announce"), key) end
		for _, id in ipairs(C().PROFILE_IDS) do isNil(C().PRESETS[id].announce, id) end
	end)

	it("are added, off, to data of schemas 9 and 8 without them, every saved choice kept, once", function()
		for _, schema in ipairs({ 9, 8 }) do
			saved({ schema = schema, settings = { theme = "warden", vigil = { enabled = false } } })
			deepEq(C():Get(ALL), ON, "schema " .. schema)
			eq(C():Get("account.settings.theme"), "warden")
			eq(C():Get("account.settings.vigil.enabled"), false)
			eq(#C().issues, 0)
			local first = C().Copy(AzerothThreatwardenDB)
			Mock.Reload()
			deepEq(AzerothThreatwardenDB, first)
		end
	end)

	it("go back to off and to the group when damaged: never on by mistake", function()
		for _, bad in ipairs({ "true", 1, "yes" }) do
			saved({ schema = 9, settings = { announce = { enabled = bad, channel = "yell" } } })
			deepEq(C():Get(ALL), ON, tostring(bad))
			eq(#C().issues, 2)
		end
		saved({ schema = 9, settings = { announce = true } })
		deepEq(C():Get(ALL), ON)
		eq(C().db.account.corrupt[1].path, ALL)
	end)

	it("take only their own values, survive a reload and go back with Reset settings", function()
		for _, bad in ipairs({ 1, "true" }) do falsy(C():Set(ALL .. ".enabled", bad)) end
		for _, bad in ipairs({ "party", "yell", "SAY", true, 1 }) do falsy(C():Set(ALL .. ".channel", bad), tostring(bad)) end
		falsy(C():Set(ALL, {}), "a container")
		truthy(C():Set(ALL .. ".enabled", true))
		truthy(C():Set(ALL .. ".channel", "say"))
		Mock.Reload()
		deepEq(C():Get(ALL), { enabled = true, channel = "say" })
		truthy(C():ResetSettings())
		deepEq(C():Get(ALL), ON)
		deepEq(C().ANNOUNCE_DEFAULTS, ON)
	end)
end)

describe("the keys of the pool alert (M24.5, SPEC-02 §3.25)", function()
	local ALL = "account.settings.vigil.pool"
	local POS_PATH = "char.ui.vigil.pool.pos"
	local OFF = { enabled = false, size = "medium" }
	local POS = { point = "CENTER", relativePoint = "CENTER", x = -40, y = 200 }
	local function saved(account, char)
		boot(function(M) M.saved = { AzerothThreatwardenDB = account, AzerothThreatwardenCharDB = char } end)
	end

	it("give a new installation the alert off at the medium size and no place, with the switch off, no new schema", function()
		boot(function(M) M.features = { poolalert = false } end)
		eq(Mock.ns.Features.On("poolalert"), false)
		eq(C().SCHEMAS.account, 9)
		deepEq(C():Get(ALL), OFF)
		deepEq(C().VIGIL_DEFAULTS.pool, OFF)
		isNil(C():Get(POS_PATH))
		eq(#C().issues, 0)
		for _, key in ipairs(C().PROFILE_KEYS) do falsy(key:find("^vigil"), key) end
	end)

	it("are added to data without them, every saved choice kept", function()
		saved({ schema = 9, settings = { vigil = { enabled = false, cursor = { size = 20 } } } },
			{ schema = 3, ui = { vigil = { pos = POS } } })
		deepEq(C():Get(ALL), OFF)
		eq(C():Get("account.settings.vigil.enabled"), false)
		eq(C():Get("account.settings.vigil.cursor.size"), 20)
		deepEq(C():Get("char.ui.vigil.pos"), POS)
		isNil(C():Get(POS_PATH))
		eq(#C().issues, 0)
	end)

	it("go back to off and medium when damaged, and a damaged place is dropped", function()
		saved({ schema = 9, settings = { vigil = { pool = { enabled = "yes", size = "huge" } } } },
			{ schema = 3, ui = { vigil = { pool = { pos = "left" } } } })
		deepEq(C():Get(ALL), OFF)
		isNil(C():Get(POS_PATH))
		eq(#C().issues, 3)
		saved({ schema = 9, settings = { vigil = { pool = true } } }, { schema = 3, ui = { vigil = { pool = 5 } } })
		deepEq(C():Get(ALL), OFF)
		isNil(C():Get(POS_PATH))
	end)

	it("take only their own values, survive a reload and go back with Reset settings, the place staying", function()
		for _, bad in ipairs({ 1, "true" }) do falsy(C():Set(ALL .. ".enabled", bad)) end
		for _, bad in ipairs({ "huge", "Medium", 1, true }) do falsy(C():Set(ALL .. ".size", bad), tostring(bad)) end
		falsy(C():Set(ALL, {}), "a container")
		falsy(C():Set(POS_PATH, { point = "NOWHERE" }))
		truthy(C():Set(ALL .. ".enabled", true))
		truthy(C():Set(ALL .. ".size", "large"))
		truthy(C():Set(POS_PATH, POS))
		Mock.Reload()
		deepEq(C():Get(ALL), { enabled = true, size = "large" })
		deepEq(C():Get(POS_PATH), POS)
		truthy(C():ResetSettings())
		deepEq(C():Get(ALL), OFF)
		deepEq(C():Get(POS_PATH), POS, "a place is per character: Reset settings does not move windows")
	end)
end)

describe("the keys of the functions (M23.2, SPEC-02 §3.26, ADR 0034)", function()
	local ALL = "account.settings.features"
	local IDS = { "aggroLost", "analytics", "coachFlee", "coachPet", "export", "monitor", "plateThreat", "replay", "reports",
		"signals", "timeToPull", "timeline", "news" }   -- `news` since M25.3 (SPEC-02 §3.27)
	local IN_PROFILES = { "coachFlee", "coachPet", "signals", "timeToPull" }
	local function all(ids, value)
		local out = {}
		for _, id in ipairs(ids) do out[id] = value end
		return out
	end
	local function has(list, value)
		for _, v in ipairs(list) do if v == value then return true end end
		return false
	end
	local function saved(account, char, features)
		boot(function(M)
			M.saved = { AzerothThreatwardenDB = account, AzerothThreatwardenCharDB = char }
			M.features = features
		end)
	end

	it("give a new installation all of them, on, with the switch off too, and no new schema", function()
		boot(function(M) M.features = { featuretoggles = false } end)
		eq(Mock.ns.Features.On("featuretoggles"), false)
		eq(C().SCHEMAS.account, 9, "a schema 10 would make a return to v0.22.0 read-only")
		eq(C().SCHEMAS.char, 3)
		deepEq(C().FEATURE_DEFAULTS, all(IDS, true))
		deepEq(C():Get(ALL), all(IDS, true))
		for _, id in ipairs(IDS) do eq(C().rules[ALL .. "." .. id].type, "boolean", id) end
		eq(#C().issues, 0)
	end)

	it("are in the profiles only for the Coach and the other mobs, on in the three presets (SPEC-09 Q159)", function()
		truthy(has(C().PROFILE_GROUPS, "features"))
		for _, id in ipairs(IDS) do eq(has(C().PROFILE_KEYS, "features." .. id), has(IN_PROFILES, id), id) end
		for _, id in ipairs(C().PROFILE_IDS) do
			deepEq(C().PRESETS[id].features, all(IN_PROFILES, true), id)
			deepEq(AzerothThreatwardenDB.profiles[id].features, all(IN_PROFILES, true), id)
		end
	end)

	-- A player of schema 7, 8 or 9: every setting that has a rule holds a value that is not its default, the profiles and the
	-- character too. Nothing of it may change, whatever the version it comes from.
	local function other(rule, default)
		if rule.type == "boolean" then return not default end
		if rule.enum then
			for _, v in ipairs(rule.enum) do if v ~= default then return v end end
		end
		if rule.type == "number" then return default == rule.max and rule.max - 1 or rule.max end
	end
	local function playerOf(from)
		local C = C()
		local account, char = C.Copy(C.defaults.account), C.Copy(C.defaults.char)
		local function put(root, path, value)
			local node, key = root, nil
			for part in path:gmatch("[^.]+") do
				if key then node = node[key] end
				key = part
			end
			local was = node[key]
			node[key] = value(was)
		end
		local count = 0
		for path, rule in pairs(C.rules) do
			local scope, rest = path:match("^(%a+)%.(.+)$")
			if not rule.container and (rule.type == "boolean" or rule.enum or (rule.type == "number" and rule.max))
				and not path:find("%.features%.") and not path:find("^char%.profile") and not path:find("language") then
				put(scope == "account" and account or char, rest, function(was) return other(rule, was) end)
				count = count + 1
			end
		end
		local function pair(m) m.warning, m.danger = 60, 88 end
		pair(account.settings.monitor)
		for _, p in pairs(account.profiles) do pair(p.monitor) p.features = nil end
		account.settings.features = nil
		account.settings.recording.notice = true     -- step 8 turns an *off* of before on, once (SPEC-09 Q32)
		account.schema = from
		char.profile = { active = "tank", auto = true }     -- one already chosen: the login applies nothing
		truthy(count > 150, "settings changed: " .. count)
		return account, char
	end
	for _, from in ipairs({ 9, 8, 7 }) do
		it("are added to data of schema " .. from .. ": every saved choice is the same after two loads", function()
			local account, char = playerOf(from)
			local before, charBefore = C().Copy(account), C().Copy(char)
			saved(account, char)
			local function check(round)
				deepEq(AzerothThreatwardenCharDB, charBefore, round)
				eq(AzerothThreatwardenDB.schema, 9)
				deepEq(C():Get(ALL), all(IDS, true), round)
				local now = C().Copy(AzerothThreatwardenDB)
				now.schema, now.settings.features = from, nil
				for _, id in ipairs(C().PROFILE_IDS) do
					deepEq(now.profiles[id].features, all(IN_PROFILES, true), round .. " " .. id)
					now.profiles[id].features = nil
				end
				deepEq(now, before, round)
				eq(#C().issues, 0, issues())
				falsy(C():IsReadOnly())
			end
			check("the first load")
			local first = C().Copy(AzerothThreatwardenDB)
			Mock.Reload()
			check("the second load")
			deepEq(AzerothThreatwardenDB, first)
		end)
	end

	it("keep a choice, and put a damaged value back to its default one by one (in a profile to its preset)", function()
		saved({ schema = 9, settings = { features = { monitor = false, replay = "no", export = 0, signals = false, later = 7 } },
			profiles = { healer = { features = { signals = false, coachPet = "yes" } }, tank = { features = 5 } } }, nil,
			{ profiles = false })
		local want = all(IDS, true)
		want.monitor, want.signals, want.later = false, false, 7
		deepEq(C():Get(ALL), want, "a key that is not known stays")
		contains(issues(), ALL .. ".replay: reset")
		contains(issues(), ALL .. ".export: reset")
		contains(issues(), "account.profiles.healer.features.coachPet: reset")
		local profiles = AzerothThreatwardenDB.profiles
		deepEq(profiles.healer.features, { signals = false, coachPet = true, coachFlee = true, timeToPull = true })
		deepEq(profiles.tank.features, all(IN_PROFILES, true))
		eq(#C().issues, 4, issues())
		saved({ schema = 9, settings = { features = "all of them" } })
		deepEq(C():Get(ALL), all(IDS, true))
		eq(C().db.account.corrupt[1].path, ALL)
	end)

	it("take a yes or a no only, survive a reload and come back with Reset settings", function()
		falsy(C():Set(ALL .. ".replay", "off"))
		falsy(C():Set(ALL, {}), "a container")
		falsy(C():Set(ALL .. ".later", true), "a key with no rule")
		truthy(C():Set(ALL .. ".replay", false))
		truthy(C():Set(ALL .. ".signals", false))
		Mock.Reload()
		eq(C():Get(ALL .. ".replay"), false)
		eq(C():Get(ALL .. ".signals"), false)
		truthy(C():ResetSettings())
		deepEq(C():Get(ALL), all(IDS, true))
		deepEq(C().FEATURE_DEFAULTS, all(IDS, true))
	end)

	it("of a newer schema stay as they are", function()
		saved({ schema = 10, settings = { features = { replay = "later" } } })
		truthy(C():IsReadOnly("account"))
		eq(AzerothThreatwardenDB.settings.features.replay, "later")
	end)
end)

describe("the version of the news (M25.3, SPEC-13 §4.1, SPEC-02 §3.27)", function()
	local SEEN = "account.newsSeen"
	local function saved(account)
		boot(function(M) M.saved = { AzerothThreatwardenDB = account } end)
	end

	it("is not known in a new installation and in data without it, with no new schema and outside the settings", function()
		eq(C():Get(SEEN), "")
		eq(C().SCHEMAS.account, 9)
		isNil(AzerothThreatwardenDB.settings.newsSeen)
		falsy(C().PROFILE_PATHS["account.settings.features.news"], "the same for every role")
		for _, from in ipairs({ 9, 8, 7 }) do
			saved({ schema = from, settings = { theme = "warden" } })
			for round = 1, 2 do
				eq(AzerothThreatwardenDB.newsSeen, "", from .. " " .. round)
				eq(AzerothThreatwardenDB.settings.features.news, true)
				eq(AzerothThreatwardenDB.settings.theme, "warden")
				eq(AzerothThreatwardenDB.schema, 9)
				eq(#C().issues, 0, issues())
				falsy(C():IsReadOnly())
				Mock.Reload()
			end
		end
	end)

	it("keeps what was saved, in data of the schemas 9, 8 and 7, through two loads", function()
		for _, from in ipairs({ 9, 8, 7 }) do
			saved({ schema = from, newsSeen = "0.23.1", settings = { features = { news = false } } })
			for _ = 1, 2 do
				eq(C():Get(SEEN), "0.23.1", from)
				eq(C():Get("account.settings.features.news"), false)
				eq(#C().issues, 0, issues())
				Mock.Reload()
			end
		end
	end)

	it("takes a version or nothing; anything else goes back to not known and is said", function()
		for _, bad in ipairs({ "v0.24.0", "0.24", "0.24.0-rc.1", "latest", 24, true, { "0.24.0" } }) do
			falsy(C():Set(SEEN, bad), tostring(bad))
			saved({ schema = 9, newsSeen = bad })
			eq(C():Get(SEEN), "", tostring(bad))
			contains(issues(), SEEN .. ": reset")
		end
		truthy(C():Set(SEEN, "0.24.0"))
		truthy(C():Set(SEEN, ""))
	end)

	it("is not touched by Reset settings, nor by a change of profile", function()
		boot(function(M) M.features = { profiles = true } end)
		truthy(C():Set(SEEN, "0.24.0"))
		truthy(C():Set("account.settings.features.news", false))
		truthy(Mock.ns.Profiles.Switch("tank"))
		eq(C():Get(SEEN), "0.24.0")
		eq(C():Get("account.settings.features.news"), false, "not in the profiles")
		truthy(C():ResetSettings())
		eq(C():Get(SEEN), "0.24.0", "or the popup would come back")
		eq(C():Get("account.settings.features.news"), true)
	end)

	it("of a newer schema stays as it is and is not written", function()
		saved({ schema = 10, newsSeen = "0.30.0" })
		falsy(C():Set(SEEN, "0.24.0"))
		eq(AzerothThreatwardenDB.newsSeen, "0.30.0")
	end)
end)

describe("a batch of changes (Config:Batch, M23.2)", function()
	local S = "account.settings."
	-- What every listener is told: the path, whether more follow, and the theme and the sound at that moment.
	local function heard()
		local list = {}
		Mock.ns.Bus.On("CONFIG_CHANGED", function(path)
			list[#list + 1] = ("%s %s %s %s"):format(path:gsub("^account%.settings%.", ""), tostring(C().more),
				C():Get(S .. "theme"), tostring(C():Get(S .. "alerts.sound")))
		end)
		return list
	end

	it("stores every value before the first event, and says which one is the last", function()
		local list = heard()
		eq(C().more, false)
		deepEq({ C():Batch(function()
			truthy(C():Set(S .. "theme", "aurora"))
			eq(C():Get(S .. "theme"), "aurora", "stored at once")
			eq(#list, 0)
			truthy(C():SetThresholds(60, 90))
			truthy(C():Set(S .. "effects", true), "the same value: no event")
			falsy(C():Set(S .. "marks", "nothing"), "a wrong value is refused as ever")
			truthy(C():Set(S .. "alerts.sound", true))
		end) }, { true })
		deepEq(list, { "theme true aurora true", "monitor.warning true aurora true", "monitor.danger true aurora true",
			"alerts.sound false aurora true" })
		eq(C().more, false)
	end)

	it("tells a value changed twice once, and nothing at all when nothing changed", function()
		local list = heard()
		C():Batch(function()
			C():Set(S .. "theme", "aurora")
			C():Set(S .. "alerts.sound", true)
			C():Set(S .. "theme", "warden")
		end)
		deepEq(list, { "theme true warden true", "alerts.sound false warden true" })
		C():Batch(function() C():Set(S .. "theme", "warden") end)
		eq(#list, 2)
	end)

	it("inside another one only adds to it", function()
		local list = heard()
		C():Batch(function()
			C():Set(S .. "theme", "aurora")
			C():Batch(function() C():Set(S .. "alerts.sound", true) end)
			eq(#list, 0)
		end)
		eq(#list, 2)
	end)

	it("begun by a listener of another one, a reset too, leaves the outer one waiting for its own last", function()
		local list = {}
		Mock.ns.Bus.On("CONFIG_CHANGED", function(path)
			if path == S .. "theme" then
				C():Batch(function() C():Set(S .. "effects", false) C():Set(S .. "animations", false) end)
				C():ResetWindow()
			end
			list[#list + 1] = path:match("[^.]+$") .. " " .. tostring(C().more)
		end)
		truthy(C():Set("char.ui.scale", 1.2))
		list[1] = nil
		C():Batch(function()
			C():Set(S .. "theme", "aurora")
			C():Set(S .. "alerts.sound", true)
		end)
		deepEq(list, { "effects true", "animations true", "scale true", "theme true", "sound false" })
		eq(C().more, false)
	end)

	it("with an error keeps and tells what was stored, says the error and is over", function()
		local list = heard()
		local ok, err = C():Batch(function()
			C():Set(S .. "theme", "aurora")
			error("stop here", 0)
		end)
		eq(ok, false)
		eq(err, "stop here")
		deepEq(list, { "theme false aurora false" })
		truthy(C():Set(S .. "alerts.sound", true))
		eq(#list, 2, "outside the batch each change is told at once")
	end)
end)
