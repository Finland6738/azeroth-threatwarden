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

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Lze sesílání přerušit?",
	N1_1_0_CASTBAR_L = "Na ukazatelích to říká barva a symbol.",
	N1_1_0_CASTBAR_W = "Lišta sesílání na ukazatelích Plateswarden to říká barvou a symbolem, pokud to hra prozradí. Ve hře zatím nevyzkoušeno.",
	N1_1_0_CASTBAR_1 = "Modrá, ruka: lze přerušit.",
	N1_1_0_CASTBAR_2 = "Žlutá, stopky: lze, ale tvoje schopnost není připravena.",
	N1_1_0_CASTBAR_3 = "Šedá, zámek: nelze. Fialová, otazník: není známo.",
	N1_1_0_COACHMAY_T = "Přerušit? když to nikdo neví",
	N1_1_0_COACHMAY_L = "Coach už neříká, že můžeš přerušit, když to není známo.",
	N1_1_0_TOOLTIPS_T = "Tooltipy v barvách motivu",
	N1_1_0_TOOLTIPS_L = "Všechny tooltipy addonu, i ten u tlačítka u minimapy.",

	-- 1.0.0
	N1_0_0_V1_T = "Verze 1.0.0: všechny funkce",
	N1_0_0_V1_L = "Každá funkce je v addonu. Některé ještě nebyly ve hře vyzkoušeny.",
	N1_0_0_TIMETOPULL_T = "Čas do převzetí, v Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "Předpověď: kdy může mob změnit majitele, až 10 s.",
	N1_0_0_PREAGGRO_T = "Počítat nepřátele před pullem",
	N1_0_0_PREAGGRO_L = "Odhad, vypnutý, dokud ho nezapneš v Dungeon Focus.",
	N1_0_0_COACHFLEE_T = "Signál: může utéct",
	N1_0_0_COACHFLEE_L = "Zatím mlčí: čeká na ověření ve hře.",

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

} end)
