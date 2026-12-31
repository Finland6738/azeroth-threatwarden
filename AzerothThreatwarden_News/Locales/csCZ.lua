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

	-- 1.3.0
	N1_3_0_LEGEND_T = "Legenda přímo ve hře",
	N1_3_0_LEGEND_L = "Co znamená každá barva, ikona a značka.",
	N1_3_0_LEGEND_W = "Stránka v Nastavení ukáže každou s obrázkem, jen pro to, co máš zapnuté. Ve hře zatím nevyzkoušeno.",
	N1_3_0_LEGEND_1 = "Otevři Nastavení a pak stránku Legenda.",
	N1_3_0_LEGEND_2 = "Nebo napiš /atw legend do chatu.",
	N1_3_0_WARD_T = "Stráž, stav tanka",
	N1_3_0_WARD_L = "Držet nepřítele bez role tanka teď znamená Nebezpečí.",
	N1_3_0_WARD_W = "Tank, který drží nepřítele s rezervou, čte Stráž místo Bezpečné, s magnetem a vlastní barvou. Ve hře zatím nevyzkoušeno.",
	N1_3_0_WARD_1 = "Nastav roli tanka, jinak je držení nepřítele Nebezpečí.",
	N1_3_0_WARD_2 = "O samotě je držení nepřítele Nebezpečí, i pro tanka.",
	N1_3_0_WARD_3 = "Drží-li ho tvůj mazlíček a skupina nemá tanka, je to Bezpečné.",
	N1_3_0_PLATES_T = "Zůstávají ukazatele addonu",
	N1_3_0_PLATES_L = "Ukazatele hry by se v boji neměly vracet. Zatím nezkoušeno.",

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

} end)
