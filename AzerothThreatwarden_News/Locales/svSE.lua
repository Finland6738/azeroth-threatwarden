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

	-- 1.0.0
	N1_0_0_V1_T = "Version 1.0.0: alla funktioner",
	N1_0_0_V1_L = "Varje funktion finns i addonet. Vissa är ännu inte provade i spelet.",
	N1_0_0_TIMETOPULL_T = "Tid till pull, i Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "En förutsägelse: när en mob kan byta hållare, upp till 10 s.",
	N1_0_0_PREAGGRO_T = "Räkna fiender före en pull",
	N1_0_0_PREAGGRO_L = "En gissning, av tills du slår på den i Dungeon Focus.",
	N1_0_0_COACHFLEE_T = "Signal: kan fly",
	N1_0_0_COACHFLEE_L = "Tyst tills vidare: den väntar på en kontroll i spelet.",

} end)
