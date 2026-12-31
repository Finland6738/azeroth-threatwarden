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

	-- 1.3.0
	N1_3_0_LEGEND_T = "Een legenda in het spel",
	N1_3_0_LEGEND_L = "Wat elke kleur, elk pictogram en elk teken betekent.",
	N1_3_0_LEGEND_W = "Een pagina in Instellingen toont elk met een plaatje, alleen voor wat je aan hebt staan. Nog niet in het spel getest.",
	N1_3_0_LEGEND_1 = "Open Instellingen en dan de pagina Legenda.",
	N1_3_0_LEGEND_2 = "Of typ /atw legend in de chat.",
	N1_3_0_WARD_T = "Wacht, de status van de tank",
	N1_3_0_WARD_L = "Een vijand vasthouden zonder tank te zijn is nu Gevaar.",
	N1_3_0_WARD_W = "Een tank die een vijand met ruimte vasthoudt, ziet Wacht in plaats van Veilig, met een magneet en eigen kleur. Nog niet in het spel getest.",
	N1_3_0_WARD_1 = "Kies de tankrol, anders is een vijand vasthouden Gevaar.",
	N1_3_0_WARD_2 = "Alleen is een vijand vasthouden Gevaar, tank of niet.",
	N1_3_0_WARD_3 = "Houdt je huisdier hem vast en is er geen tank, dan is het Veilig.",
	N1_3_0_PLATES_T = "Naambalken van de addon blijven",
	N1_3_0_PLATES_L = "Die van het spel horen niet terug te komen in gevecht. Niet getest.",

	-- 1.2.0
	N1_2_0_REPORTS_T = "Rapporten hebben een eigen venster",
	N1_2_0_REPORTS_L = "De Monitor blijft ernaast open. Elk gevecht is een rij.",
	N1_2_0_REPORTS_W = "Je opgenomen gevechten staan in een tabel, in een venster naast de Monitor. Het nieuwe venster is nog niet in het spel getest.",
	N1_2_0_REPORTS_1 = "Vier pictogrammen per rij: openen, replay, export, wissen.",
	N1_2_0_REPORTS_2 = "Klik op de naam van een kolom om te sorteren.",
	N1_2_0_REPORTS_3 = "Alles wissen… verwijdert elke opname, na één vraag.",
	N1_2_0_ESC_T = "Esc sluit één venster tegelijk",
	N1_2_0_ESC_L = "Eerst het laatst geopende, niet meer alles in één keer.",
	N1_2_0_PLACES_T = "Analytics per plaats",
	N1_2_0_PLACES_L = "Verbergt het spel de namen van vijanden, dan gaan gevechten per plaats.",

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

} end)
