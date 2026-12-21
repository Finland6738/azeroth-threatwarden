-- Czech news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("csCZ", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Novinky",
	NEWS_SUMMARY = "Přehled",
	NEWS_SKIPPED = "Přeskočené verze:",
	NEWS_OTHERS = "Další verze:",
	NEWS_OPEN = "Otevřít nastavení",
	NEWS_TIP_CLOSE = "Zavřít",
	NEWS_TIP_BACK = "Zpět",
	NEWS_TIP_NEXT = "Dále",
	NEWS_TIP_DONE = "Hotovo",

	-- 0.24.0
	N0_24_0_NEWS_T = "Novinky po aktualizaci",
	N0_24_0_NEWS_L = "Ukáže se jednou po aktualizaci, v klidné chvíli.",
	N0_24_0_NEWS_W = "Po aktualizaci ti okno řekne, co se změnilo. Otevře se jednou, nikdy v boji ani v instanci.",
	N0_24_0_NEWS_1 = "Přečti si přehled a kliknutím na položku zobrazíš víc.",
	N0_24_0_NEWS_2 = "Znovu ho otevřeš tlačítkem Novinky na stránce Informace.",
	N0_24_0_NEWS_3 = "Vypneš ho přepínačem na stránce Funkce.",
	N0_24_0_GROUPPLACE_T = "Vzdálenost družiny: vyberte místo",
	N0_24_0_GROUPPLACE_L = "Teď v liště zdroje; nebo pod rámečkem, či vpravo nahoře.",
	N0_24_0_PLATESCALE_T = "Volná velikost ukazatelů",
	N0_24_0_PLATESCALE_L = "Od poloviny po dvojnásobek, v kartě Plateswarden.",
	N0_24_0_LEVELS_T = "Úrovně nepřátel v barvě jako ve WoW",
	N0_24_0_LEVELS_L = "Šedá, zelená, žlutá, oranžová, červená a nahoře fialová.",

	-- 0.23.1
	N0_23_1_TICKS_T = "Průběžné aktualizace zase fungují",
	N0_23_1_TICKS_L = "Plateswarden, blízkost a záznamy se znovu aktualizují.",
	N0_23_1_PLATES_T = "Plateswarden: odznak a značky",
	N0_23_1_PLATES_L = "Kulatý odznak, disk nad pruhy a značky raidu jsou zpět.",
	N0_23_1_FONTS_T = "Vlastní písma addonu",
	N0_23_1_FONTS_L = "Teď se načítají: jména v korejštině a čínštině by měla být vidět.",
	N0_23_1_LASTFIGHT_T = "Poslední souboj zůstává",
	N0_23_1_LASTFIGHT_L = "Okna si jeho data drží, dokud nezačne další souboj.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "Přepínač pro každou funkci",
	N0_23_0_FEATURES_L = "Vypni, co nepoužíváš: nic uloženého se neztratí.",
	N0_23_0_FEATURES_W = "Každá funkce má svůj přepínač. Vypnutá nic nekreslí a nebere čas. Uložená data zůstávají.",
	N0_23_0_FEATURES_1 = "Otevři okno nastavení a pak stránku Funkce.",
	N0_23_0_FEATURES_2 = "Funkci vypneš jejím přepínačem a kdykoli ji zase zapneš.",
	N0_23_0_FEATURES_3 = "Ztlumený přepínač říká, proč ho nejde použít.",
	N0_23_0_ANNOUNCE_T = "Oznámení CC",
	N0_23_0_ANNOUNCE_L = "Volitelné: zůstává vypnuté, dokud ho nezapneš.",
	N0_23_0_ANNOUNCE_W = "Jedna zpráva v chatu skupiny nebo raidu za každé CC na tobě, pokud to hra addonu oznámí. Čtou ji ostatní.",
	N0_23_0_ANNOUNCE_1 = "Zaškrtni \"Dát skupině vědět, když na mě zapůsobí CC\".",
	N0_23_0_ANNOUNCE_2 = "Vyber kanál: \"Skupina nebo raid\" nebo \"Říct\" (jen v instancích).",
	N0_23_0_ANNOUNCE_3 = "Další podrobnosti se přidají jen tam, kde je hra nechá přečíst.",
	N0_23_0_POOL_T = "Upozornění: poškození pod nohama",
	N0_23_0_POOL_L = "Vypnuto, dokud ho nezapneš. Odhad, ne zjištění.",
} end)
