-- Releases: what the What's new popup says about the latest versions (M25.4, SPEC-13 §5). Lua 5.1. Threatwarden's own.
-- Data only: no frame, no game API, nothing saved. The structure is here and the texts are in Locales/ (one file a language,
-- 25), under keys made from the version and the id: N0_24_0_POOL_T (the title), _L (the line), _W (what it is), _1, _2, _3 (the
-- steps). The newest version first, at most three, from zero to four pieces each; a version with none has nothing to say and
-- opens no popup. A piece with `steps` (2 or 3) has a detail page and the keys _W and _1..; `open` (only with steps) is where the
-- button of the detail goes: "features" or "settings:<card>" (SPEC-13 §5.5). `icon` is a cell of the addon's icon sheet.
--
-- tools/check_news.py refuses a version without its text in every language, a text over its length, an icon or a destination
-- that does not exist, and a version that is not in CHANGELOG.md; the TOC's ## X-News-Latest must be the newest version here with
-- pieces. Writing a version: docs/RELEASING.md ("The news").
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.RELEASES = {
	{ version = "0.24.0", items = {
		{ id = "NEWS", icon = "bell", steps = 3, open = "features" },
		{ id = "GROUPPLACE", icon = "users" },
		{ id = "PLATESCALE", icon = "shield" },
		{ id = "LEVELS", icon = "star" },
	} },
	{ version = "0.23.1", items = {
		{ id = "TICKS", icon = "refresh" },
		{ id = "PLATES", icon = "shield" },
		{ id = "FONTS", icon = "book" },
		{ id = "LASTFIGHT", icon = "clock" },
	} },
	{ version = "0.23.0", items = {
		{ id = "FEATURES", icon = "gear", steps = 3, open = "features" },
		{ id = "ANNOUNCE", icon = "users", steps = 3, open = "settings:announce" },
		{ id = "POOL", icon = "school-nature" },
	} },
}
