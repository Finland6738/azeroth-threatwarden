-- Danish news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("daDK", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Nyt",
	NEWS_SUMMARY = "Overblik",
	NEWS_SKIPPED = "Sprunget over versioner:",
	NEWS_OTHERS = "Andre versioner:",
	NEWS_OPEN = "Åbn indstillingen",
	NEWS_TIP_CLOSE = "Luk",
	NEWS_TIP_BACK = "Tilbage",
	NEWS_TIP_NEXT = "Næste",
	NEWS_TIP_DONE = "Færdig",

	-- 0.24.0
	N0_24_0_NEWS_T = "Nyt efter en opdatering",
	N0_24_0_NEWS_L = "Vises én gang efter opdateringen, i et roligt øjeblik.",
	N0_24_0_NEWS_W = "Efter en opdatering fortæller et vindue, hvad der er ændret. Det åbner én gang, aldrig i kamp eller i en instans.",
	N0_24_0_NEWS_1 = "Læs overblikket og klik på et punkt for at se mere.",
	N0_24_0_NEWS_2 = "Åbn det igen med knappen Nyt på siden Info.",
	N0_24_0_NEWS_3 = "Slå det fra med dets kontakt på siden Funktioner.",
	N0_24_0_GROUPPLACE_T = "Gruppeafstand: vælg placering",
	N0_24_0_GROUPPLACE_L = "Nu i ressourcebjælken, eller under rammen eller øverst til højre.",
	N0_24_0_PLATESCALE_T = "Fri størrelse til navneplader",
	N0_24_0_PLATESCALE_L = "Fra det halve til det dobbelte, på kortet Plateswarden.",
	N0_24_0_LEVELS_T = "Fjenders niveau i farver som i WoW",
	N0_24_0_LEVELS_L = "Grå, grøn, gul, orange, rød og øverst lilla.",

	-- 0.23.1
	N0_23_1_TICKS_T = "Liveopdateringer virker igen",
	N0_23_1_TICKS_L = "Plateswarden, nærhed og optagelser opdateres igen.",
	N0_23_1_PLATES_T = "Plateswarden: badge og markører",
	N0_23_1_PLATES_L = "Rundt badge, skive over bjælkerne og raidmarkører er tilbage.",
	N0_23_1_FONTS_T = "Addonens egne skrifttyper",
	N0_23_1_FONTS_L = "De indlæses nu: navne på koreansk og kinesisk skulle kunne ses.",
	N0_23_1_LASTFIGHT_T = "Den seneste kamp bliver",
	N0_23_1_LASTFIGHT_L = "Vinduerne beholder dens data, til næste kamp begynder.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "Én kontakt for hver funktion",
	N0_23_0_FEATURES_L = "Slå fra, hvad du ikke bruger: intet gemt går tabt.",
	N0_23_0_FEATURES_W = "Hver funktion har sin egen kontakt. En slået fra tegner intet og bruger ingen tid. Det, du har gemt, bliver.",
	N0_23_0_FEATURES_1 = "Åbn indstillingsvinduet og derefter siden Funktioner.",
	N0_23_0_FEATURES_2 = "Slå en funktion fra med dens kontakt, og slå den til igen når som helst.",
	N0_23_0_FEATURES_3 = "En nedtonet kontakt siger, hvorfor den ikke kan bruges.",
	N0_23_0_ANNOUNCE_T = "CC-besked",
	N0_23_0_ANNOUNCE_L = "Valgfrit: forbliver slået fra, til du slår det til.",
	N0_23_0_ANNOUNCE_W = "Én chatbesked til din gruppe eller raid for hver CC, du rammes af, hvis spillet fortæller addonen det. Andre kan læse den.",
	N0_23_0_ANNOUNCE_1 = "Sæt hak ved \"Fortæl min gruppe, når jeg rammes af CC\".",
	N0_23_0_ANNOUNCE_2 = "Vælg kanal: \"Gruppe eller raid\" eller \"Sig\" (kun i instanser).",
	N0_23_0_ANNOUNCE_3 = "Flere detaljer tilføjes kun, hvor spillet lader addonen læse dem.",
	N0_23_0_POOL_T = "Advarsel: skade under dine fødder",
	N0_23_0_POOL_L = "Slået fra, til du slår den til. Et gæt, ikke en registrering.",
} end)
