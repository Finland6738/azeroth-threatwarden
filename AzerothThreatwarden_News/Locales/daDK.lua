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

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Kan casten afbrydes?",
	N1_1_0_CASTBAR_L = "På navnepladerne viser en farve og et symbol det.",
	N1_1_0_CASTBAR_W = "Castbaren på Plateswardens navneplader viser det med en farve og et symbol, hvis spillet afslører det. Endnu ikke prøvet i spillet.",
	N1_1_0_CASTBAR_1 = "Blå, en hånd: den kan afbrydes.",
	N1_1_0_CASTBAR_2 = "Gul, et stopur: den kan, men din evne er ikke klar.",
	N1_1_0_CASTBAR_3 = "Grå, en lås: den kan ikke. Lilla, et spørgsmålstegn: ikke kendt.",
	N1_1_0_COACHMAY_T = "Afbryd? når ingen ved det",
	N1_1_0_COACHMAY_L = "Coach siger ikke længere, at du kan afbryde, når det ikke er kendt.",
	N1_1_0_TOOLTIPS_T = "Værktøjstip i temaets farver",
	N1_1_0_TOOLTIPS_L = "Alle tilføjelsens værktøjstip, også minikortknappens.",

	-- 1.0.0
	N1_0_0_V1_T = "Version 1.0.0: alle funktioner",
	N1_0_0_V1_L = "Hver funktion er i addonet. Nogle er endnu ikke prøvet i spillet.",
	N1_0_0_TIMETOPULL_T = "Tid til pull, i Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "En forudsigelse: hvornår en mob kan skifte holder, op til 10 s.",
	N1_0_0_PREAGGRO_T = "Tæl fjender før et pull",
	N1_0_0_PREAGGRO_L = "Et gæt, slået fra, til du slår det til i Dungeon Focus.",
	N1_0_0_COACHFLEE_T = "Signal: kan flygte",
	N1_0_0_COACHFLEE_L = "Stille indtil videre: den venter på et tjek i spillet.",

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

} end)
