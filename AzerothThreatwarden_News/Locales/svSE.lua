-- Swedish news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("svSE", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Nyheter",
	NEWS_SUMMARY = "Översikt",
	NEWS_SKIPPED = "Hoppade över versioner:",
	NEWS_OTHERS = "Andra versioner:",
	NEWS_OPEN = "Öppna inställningen",
	NEWS_TIP_CLOSE = "Stäng",
	NEWS_TIP_BACK = "Tillbaka",
	NEWS_TIP_NEXT = "Nästa",
	NEWS_TIP_DONE = "Klar",

	-- 0.24.0
	N0_24_0_NEWS_T = "Nyheter efter en uppdatering",
	N0_24_0_NEWS_L = "Visas en gång efter uppdateringen, i ett lugnt ögonblick.",
	N0_24_0_NEWS_W = "Efter en uppdatering berättar ett fönster vad som ändrats. Det öppnas en gång, aldrig i strid eller i en instans.",
	N0_24_0_NEWS_1 = "Läs översikten och klicka på en punkt för mer.",
	N0_24_0_NEWS_2 = "Öppna det igen med knappen Nyheter på sidan Info.",
	N0_24_0_NEWS_3 = "Stäng av det med dess reglage på sidan Funktioner.",
	N0_24_0_GROUPPLACE_T = "Gruppavstånd: välj plats",
	N0_24_0_GROUPPLACE_L = "Nu i resursfältet; eller under ramen eller uppe till höger.",
	N0_24_0_PLATESCALE_T = "Fri storlek på namnplattor",
	N0_24_0_PLATESCALE_L = "Från hälften till dubbelt, på kortet Plateswarden.",
	N0_24_0_LEVELS_T = "Fiendernas nivåer i färg som i WoW",
	N0_24_0_LEVELS_L = "Grått, grönt, gult, orange, rött och överst lila.",

	-- 0.23.1
	N0_23_1_TICKS_T = "Liveuppdateringarna fungerar igen",
	N0_23_1_TICKS_L = "Plateswarden, närhet och inspelningar uppdateras igen.",
	N0_23_1_PLATES_T = "Plateswarden: märke och markeringar",
	N0_23_1_PLATES_L = "Runt märke, skiva över fälten och raidmarkeringar är tillbaka.",
	N0_23_1_FONTS_T = "Tilläggets egna typsnitt",
	N0_23_1_FONTS_L = "De laddas nu: namn på koreanska och kinesiska ska synas.",
	N0_23_1_LASTFIGHT_T = "Den senaste striden blir kvar",
	N0_23_1_LASTFIGHT_L = "Fönstren behåller dess data tills nästa strid börjar.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "Ett reglage för varje funktion",
	N0_23_0_FEATURES_L = "Stäng av det du inte använder: inget sparat försvinner.",
	N0_23_0_FEATURES_W = "Varje funktion har sitt eget reglage. En avstängd ritar inget och tar ingen tid. Det du sparat finns kvar.",
	N0_23_0_FEATURES_1 = "Öppna inställningsfönstret och sedan sidan Funktioner.",
	N0_23_0_FEATURES_2 = "Stäng av en funktion med dess reglage och slå på den igen när du vill.",
	N0_23_0_FEATURES_3 = "Ett nedtonat reglage säger varför det inte går att använda.",
	N0_23_0_ANNOUNCE_T = "CC-meddelande",
	N0_23_0_ANNOUNCE_L = "Valfritt: förblir avstängt tills du slår på det.",
	N0_23_0_ANNOUNCE_W = "Ett chattmeddelande till din grupp eller raid för varje CC du får, om spelet berättar det för tillägget. Andra läser det.",
	N0_23_0_ANNOUNCE_1 = "Kryssa i \"Meddela gruppen när jag får CC\".",
	N0_23_0_ANNOUNCE_2 = "Välj kanal: \"Grupp eller raid\" eller \"Säg\" (bara i instanser).",
	N0_23_0_ANNOUNCE_3 = "Fler detaljer läggs bara till där spelet låter tillägget läsa dem.",
	N0_23_0_POOL_T = "Varning: skada under fötterna",
	N0_23_0_POOL_L = "Av tills du slår på den. En gissning, ingen upptäckt.",
} end)
