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

	-- 1.2.0
	N1_2_0_REPORTS_T = "Rapporter har deres eget vindue",
	N1_2_0_REPORTS_L = "Monitor forbliver åben ved siden af. Hver kamp er en række.",
	N1_2_0_REPORTS_W = "Dine optagede kampe er i en tabel, i et vindue ved siden af Monitor. Det nye vindue er endnu ikke prøvet i spillet.",
	N1_2_0_REPORTS_1 = "Fire ikoner pr. række: åbn, replay, eksport, slet.",
	N1_2_0_REPORTS_2 = "Klik på navnet på en kolonne for at sortere.",
	N1_2_0_REPORTS_3 = "Slet alle… fjerner hver optagelse, efter ét spørgsmål.",
	N1_2_0_ESC_T = "Esc lukker ét vindue ad gangen",
	N1_2_0_ESC_L = "Det sidst åbnede først, ikke længere alle på én gang.",
	N1_2_0_PLACES_T = "Analyse efter sted",
	N1_2_0_PLACES_L = "Når spillet skjuler fjendernes navne, grupperes kampe efter sted.",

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

} end)
