-- Dutch news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("nlNL", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Nieuw",
	NEWS_SUMMARY = "Overzicht",
	NEWS_SKIPPED = "Overgeslagen versies:",
	NEWS_OTHERS = "Andere versies:",
	NEWS_OPEN = "Instelling openen",
	NEWS_TIP_CLOSE = "Sluiten",
	NEWS_TIP_BACK = "Terug",
	NEWS_TIP_NEXT = "Volgende",
	NEWS_TIP_DONE = "Klaar",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Kan de cast onderbroken worden?",
	N1_1_0_CASTBAR_L = "Op de naambalken zeggen een kleur en een symbool het.",
	N1_1_0_CASTBAR_W = "De castbalk op de naambalken van Plateswarden zegt het met een kleur en een symbool, als het spel het laat weten. Nog niet in het spel getest.",
	N1_1_0_CASTBAR_1 = "Blauw, een hand: hij kan onderbroken worden.",
	N1_1_0_CASTBAR_2 = "Geel, een stopwatch: het kan, maar je vaardigheid is niet klaar.",
	N1_1_0_CASTBAR_3 = "Grijs, een slot: het kan niet. Paars, een vraagteken: niet bekend.",
	N1_1_0_COACHMAY_T = "Onderbreken? als niemand het weet",
	N1_1_0_COACHMAY_L = "De Coach zegt niet meer dat je het kunt als het niet bekend is.",
	N1_1_0_TOOLTIPS_T = "Tooltips in de kleuren van het thema",
	N1_1_0_TOOLTIPS_L = "Alle tooltips van de addon, ook die van de minimapknop.",

	-- 1.0.0
	N1_0_0_V1_T = "Versie 1.0.0: alle functies",
	N1_0_0_V1_L = "Elke functie zit in de addon. Sommige zijn nog niet in het spel getest.",
	N1_0_0_TIMETOPULL_T = "Tijd tot pull, in Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "Een voorspelling: wanneer een mob van houder kan wisselen, tot 10 s.",
	N1_0_0_PREAGGRO_T = "Vijanden tellen voor een pull",
	N1_0_0_PREAGGRO_L = "Een gok, uit tot je het aanzet in Dungeon Focus.",
	N1_0_0_COACHFLEE_T = "Signaal: kan vluchten",
	N1_0_0_COACHFLEE_L = "Voorlopig stil: het wacht op een controle in het spel.",

	-- 0.24.0
	N0_24_0_NEWS_T = "Nieuw na een update",
	N0_24_0_NEWS_L = "Eén keer na de update, op een rustig moment.",
	N0_24_0_NEWS_W = "Na een update vertelt een venster wat er veranderd is. Het opent één keer, nooit in een gevecht of in een instance.",
	N0_24_0_NEWS_1 = "Lees het overzicht en klik op een onderdeel voor meer.",
	N0_24_0_NEWS_2 = "Open het opnieuw met de knop Nieuw op de pagina Info.",
	N0_24_0_NEWS_3 = "Zet het uit met zijn schakelaar op de pagina Functies.",
	N0_24_0_GROUPPLACE_T = "Groepsafstand: kies de plek",
	N0_24_0_GROUPPLACE_L = "Nu in de hulpbronbalk; of eronder, of rechtsboven.",
	N0_24_0_PLATESCALE_T = "Vrije grootte van naambalken",
	N0_24_0_PLATESCALE_L = "Van half tot dubbel, op de kaart Plateswarden.",
	N0_24_0_LEVELS_T = "Vijandniveaus in kleur, zoals in WoW",
	N0_24_0_LEVELS_L = "Grijs, groen, geel, oranje, rood en bovenaan paars.",

} end)
