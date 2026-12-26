-- English news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- English is the source and the fallback: a text that another language lacks shows in English. One key per line, KEY = "text".
-- The names of the addon's pages and options are the core's own words (AzerothThreatwarden/Locales/enUS.lua).
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("enUS", {
	LANGUAGE_REVIEW = "source",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "What's new",
	NEWS_SUMMARY = "Summary",
	NEWS_SKIPPED = "Skipped versions:",
	NEWS_OTHERS = "Other versions:",
	NEWS_OPEN = "Open the setting",
	NEWS_TIP_CLOSE = "Close",
	NEWS_TIP_BACK = "Back",
	NEWS_TIP_NEXT = "Next",
	NEWS_TIP_DONE = "Done",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Can the cast be interrupted?",
	N1_1_0_CASTBAR_L = "On the nameplates: a colour and a symbol say it.",
	N1_1_0_CASTBAR_W = "The cast bar of the Plateswarden nameplates says it with a colour and a symbol, if the game tells. Not tried in the game yet.",
	N1_1_0_CASTBAR_1 = "Blue, a hand: it can be interrupted.",
	N1_1_0_CASTBAR_2 = "Yellow, a stopwatch: it can, but your ability is not ready.",
	N1_1_0_CASTBAR_3 = "Grey, a lock: it cannot. Violet, a question mark: not known.",
	N1_1_0_COACHMAY_T = "Interrupt? when nobody knows",
	N1_1_0_COACHMAY_L = "The Coach no longer says you can when it is not known.",
	N1_1_0_TOOLTIPS_T = "Tooltips in the theme's colours",
	N1_1_0_TOOLTIPS_L = "Every tooltip of the addon, the minimap button's too.",

	-- 1.0.0
	N1_0_0_V1_T = "Version 1.0.0: all the functions",
	N1_0_0_V1_L = "Every function is in. Some are not tried in the game yet.",
	N1_0_0_TIMETOPULL_T = "Time to pull, in Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "A prediction: when a mob may change hands, up to 10 s.",
	N1_0_0_PREAGGRO_T = "Count enemies before a pull",
	N1_0_0_PREAGGRO_L = "A guess, off until you turn it on in Dungeon Focus.",
	N1_0_0_COACHFLEE_T = "Signal: may flee",
	N1_0_0_COACHFLEE_L = "Quiet for now: it waits for a check in the game.",

	-- 0.24.0
	N0_24_0_NEWS_T = "What's new, after an update",
	N0_24_0_NEWS_L = "Shown once after an update, in a quiet moment.",
	N0_24_0_NEWS_W = "After an update a window tells you what changed. It opens once, never in a fight or in an instance.",
	N0_24_0_NEWS_1 = "Read the summary and click a piece to see more.",
	N0_24_0_NEWS_2 = "Open it again with the What's new button on the Info page.",
	N0_24_0_NEWS_3 = "Turn it off with its switch on the Features page.",
	N0_24_0_GROUPPLACE_T = "Group distance: choose the place",
	N0_24_0_GROUPPLACE_L = "Now in the power bar; or below, or top right.",
	N0_24_0_PLATESCALE_T = "A free size for the nameplates",
	N0_24_0_PLATESCALE_L = "From half to double, in the Plateswarden card.",
	N0_24_0_LEVELS_T = "Mob levels in colour, as in WoW",
	N0_24_0_LEVELS_L = "Grey, green, yellow, orange, red and purple on top.",

} end)
