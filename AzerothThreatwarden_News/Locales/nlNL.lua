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

	-- 0.23.1
	N0_23_1_TICKS_T = "Live-updates werken weer",
	N0_23_1_TICKS_L = "Plateswarden, nabijheid en opnames updaten weer.",
	N0_23_1_PLATES_T = "Plateswarden: badge en markeringen",
	N0_23_1_PLATES_L = "Ronde badge, schijf boven de balken en raidmarkeringen zijn terug.",
	N0_23_1_FONTS_T = "De eigen lettertypen van de addon",
	N0_23_1_FONTS_L = "Ze laden nu: namen in het Koreaans en Chinees zouden te zien moeten zijn.",
	N0_23_1_LASTFIGHT_T = "Het laatste gevecht blijft",
	N0_23_1_LASTFIGHT_L = "De vensters houden de gegevens vast tot het volgende gevecht begint.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "Een schakelaar voor elke functie",
	N0_23_0_FEATURES_L = "Zet uit wat je niet gebruikt: niets wat je bewaarde gaat verloren.",
	N0_23_0_FEATURES_W = "Elke functie heeft een eigen schakelaar. Een uitgezette tekent niets en kost geen tijd. Wat je bewaarde, blijft.",
	N0_23_0_FEATURES_1 = "Open het instellingenvenster en dan de pagina Functies.",
	N0_23_0_FEATURES_2 = "Zet een functie uit met zijn schakelaar en op elk moment weer aan.",
	N0_23_0_FEATURES_3 = "Een gedimde schakelaar zegt waarom hij niet kan worden gebruikt.",
	N0_23_0_ANNOUNCE_T = "CC-melding",
	N0_23_0_ANNOUNCE_L = "Optioneel: blijft uit tot je het aanzet.",
	N0_23_0_ANNOUNCE_W = "Eén chatbericht naar je groep of raid voor elke CC die je krijgt, als het spel het de addon laat weten. Anderen lezen het.",
	N0_23_0_ANNOUNCE_1 = "Vink \"Mijn groep waarschuwen als ik onder CC sta\" aan.",
	N0_23_0_ANNOUNCE_2 = "Kies het kanaal: \"Groep of raid\" of \"Zeg\" (alleen in instances).",
	N0_23_0_ANNOUNCE_3 = "Meer details komen er alleen bij waar het spel ze laat lezen.",
	N0_23_0_POOL_T = "Melding: schade onder je voeten",
	N0_23_0_POOL_L = "Uit tot je het aanzet. Een gok, geen detectie.",
} end)
