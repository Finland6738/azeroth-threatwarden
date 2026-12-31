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

	-- 1.3.0
	N1_3_0_LEGEND_T = "En förklaring i spelet",
	N1_3_0_LEGEND_L = "Vad varje färg, ikon och märke betyder.",
	N1_3_0_LEGEND_W = "En sida i Inställningar visar var och en med en bild, bara för det du har på. Inte provat i spelet än.",
	N1_3_0_LEGEND_1 = "Öppna Inställningar och sedan sidan Förklaring.",
	N1_3_0_LEGEND_2 = "Eller skriv /atw legend i chatten.",
	N1_3_0_WARD_T = "Vakt, tankens läge",
	N1_3_0_WARD_L = "Att hålla en fiende utan att vara tank är nu Fara.",
	N1_3_0_WARD_W = "En tank som håller en fiende med utrymme ser Vakt i stället för Säker, med en magnet och egen färg. Inte provat i spelet än.",
	N1_3_0_WARD_1 = "Välj tankrollen, annars är det Fara att hålla en fiende.",
	N1_3_0_WARD_2 = "Ensam är det Fara att hålla en fiende, tank eller inte.",
	N1_3_0_WARD_3 = "Håller ditt husdjur den och gruppen saknar tank är det Säker.",
	N1_3_0_PLATES_T = "Tilläggets plattor blir kvar",
	N1_3_0_PLATES_L = "Spelets bör inte komma tillbaka i strid. Inte provat än.",

	-- 1.2.0
	N1_2_0_REPORTS_T = "Rapporter har ett eget fönster",
	N1_2_0_REPORTS_L = "Monitor är kvar öppen bredvid. Varje strid är en rad.",
	N1_2_0_REPORTS_W = "Dina inspelade strider finns i en tabell, i ett fönster bredvid Monitor. Det nya fönstret är inte provat i spelet än.",
	N1_2_0_REPORTS_1 = "Fyra ikoner per rad: öppna, repris, exportera, ta bort.",
	N1_2_0_REPORTS_2 = "Klicka på en kolumns namn för att sortera.",
	N1_2_0_REPORTS_3 = "Ta bort alla… raderar varje inspelning, efter en fråga.",
	N1_2_0_ESC_T = "Esc stänger ett fönster i taget",
	N1_2_0_ESC_L = "Det senast öppnade först, inte längre alla på en gång.",
	N1_2_0_PLACES_T = "Analys efter plats",
	N1_2_0_PLACES_L = "När spelet döljer fiendernas namn grupperas strider efter plats.",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Kan casten avbrytas?",
	N1_1_0_CASTBAR_L = "På namnplattorna visar en färg och en symbol det.",
	N1_1_0_CASTBAR_W = "Castmätaren på Plateswardens namnplattor visar det med en färg och en symbol, om spelet avslöjar det. Inte provat i spelet än.",
	N1_1_0_CASTBAR_1 = "Blå, en hand: den kan avbrytas.",
	N1_1_0_CASTBAR_2 = "Gul, ett stoppur: den kan det, men din förmåga är inte redo.",
	N1_1_0_CASTBAR_3 = "Grå, ett lås: den kan inte. Lila, ett frågetecken: inte känt.",
	N1_1_0_COACHMAY_T = "Avbryt? när ingen vet",
	N1_1_0_COACHMAY_L = "Coach säger inte längre att du kan avbryta när det inte är känt.",
	N1_1_0_TOOLTIPS_T = "Verktygstips i temats färger",
	N1_1_0_TOOLTIPS_L = "Alla tilläggets verktygstips, även minikartknappens.",

} end)
