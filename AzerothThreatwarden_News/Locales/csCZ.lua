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

	-- 1.2.0
	N1_2_0_REPORTS_T = "Zprávy mají vlastní okno",
	N1_2_0_REPORTS_L = "Monitor zůstává otevřený vedle. Každý boj je řádek.",
	N1_2_0_REPORTS_W = "Nahrané boje jsou v tabulce, v okně vedle Monitoru. Nové okno zatím nebylo ve hře vyzkoušeno.",
	N1_2_0_REPORTS_1 = "Čtyři ikony v řádku: otevřít, záznam, export, smazat.",
	N1_2_0_REPORTS_2 = "Klikni na název sloupce a seřadíš podle něj.",
	N1_2_0_REPORTS_3 = "Smazat vše… odstraní každou nahrávku, po jedné otázce.",
	N1_2_0_ESC_T = "Esc zavírá okna po jednom",
	N1_2_0_ESC_L = "Nejdřív naposledy otevřené, už ne všechna najednou.",
	N1_2_0_PLACES_T = "Analytika podle místa",
	N1_2_0_PLACES_L = "Když hra skryje jména nepřátel, boje jsou seskupené podle místa.",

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

} end)
