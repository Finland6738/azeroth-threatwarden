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

	-- 1.3.0
	N1_3_0_LEGEND_T = "En forklaring i spillet",
	N1_3_0_LEGEND_L = "Hvad hver farve, hvert ikon og tegn betyder.",
	N1_3_0_LEGEND_W = "En side i Indstillinger viser hver med et billede, kun for det, du har slået til. Endnu ikke prøvet i spillet.",
	N1_3_0_LEGEND_1 = "Åbn Indstillinger og derefter siden Forklaring.",
	N1_3_0_LEGEND_2 = "Eller skriv /atw legend i chatten.",
	N1_3_0_WARD_T = "Vagt, tankens tilstand",
	N1_3_0_WARD_L = "At holde en fjende uden at være tank er nu Fare.",
	N1_3_0_WARD_W = "En tank, der holder en fjende med plads, ser Vagt i stedet for Sikker, med en magnet og egen farve. Endnu ikke prøvet i spillet.",
	N1_3_0_WARD_1 = "Vælg tankrollen, ellers er det Fare at holde en fjende.",
	N1_3_0_WARD_2 = "Alene er det Fare at holde en fjende, tank eller ej.",
	N1_3_0_WARD_3 = "Holder dit kæledyr den, og gruppen ingen tank har, er det Sikker.",
	N1_3_0_PLATES_T = "Tilføjelsens navneplader bliver",
	N1_3_0_PLATES_L = "Spillets bør ikke vende tilbage i kamp. Endnu ikke prøvet.",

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

} end)
