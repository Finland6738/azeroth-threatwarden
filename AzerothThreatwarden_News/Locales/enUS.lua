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

	-- 0.23.1
	N0_23_1_TICKS_T = "Live updates work again",
	N0_23_1_TICKS_L = "Plateswarden, proximity and recordings update again.",
	N0_23_1_PLATES_T = "Plateswarden: badge and markers",
	N0_23_1_PLATES_L = "Round badge, disc over the bars, raid markers back.",
	N0_23_1_FONTS_T = "The addon's own fonts",
	N0_23_1_FONTS_L = "They load now: Korean and Chinese names should show.",
	N0_23_1_LASTFIGHT_T = "The last fight stays",
	N0_23_1_LASTFIGHT_L = "The windows keep its data until the next fight starts.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "A switch for each function",
	N0_23_0_FEATURES_L = "Turn off what you do not use; nothing you saved is lost.",
	N0_23_0_FEATURES_W = "Each function has its own switch. One that is off draws nothing and uses no time. What you saved is kept.",
	N0_23_0_FEATURES_1 = "Open the Settings window, then the Features page.",
	N0_23_0_FEATURES_2 = "Turn a function off with its switch, and on again any time.",
	N0_23_0_FEATURES_3 = "A dimmed switch says why it cannot be used.",
	N0_23_0_ANNOUNCE_T = "Crowd control announcement",
	N0_23_0_ANNOUNCE_L = "Optional: it stays off until you turn it on.",
	N0_23_0_ANNOUNCE_W = "One chat message to your party or raid for each crowd control you suffer, if the game lets the addon know. Others read it.",
	N0_23_0_ANNOUNCE_1 = "Tick \"Tell my group when I am crowd controlled\".",
	N0_23_0_ANNOUNCE_2 = "Pick the channel: \"Party or raid\" or \"Say\" (instances only).",
	N0_23_0_ANNOUNCE_3 = "More details come only where the game lets the addon read them.",
	N0_23_0_POOL_T = "Alert: damage under your feet",
	N0_23_0_POOL_L = "Off until you turn it on. A guess, not a detection.",
} end)
