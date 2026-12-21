-- Romanian news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("roRO", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Noutăți",
	NEWS_SUMMARY = "Rezumat",
	NEWS_SKIPPED = "Versiuni sărite:",
	NEWS_OTHERS = "Alte versiuni:",
	NEWS_OPEN = "Deschide setarea",
	NEWS_TIP_CLOSE = "Închide",
	NEWS_TIP_BACK = "Înapoi",
	NEWS_TIP_NEXT = "Înainte",
	NEWS_TIP_DONE = "Gata",

	-- 0.24.0
	N0_24_0_NEWS_T = "Noutăți după o actualizare",
	N0_24_0_NEWS_L = "Se arată o dată după actualizare, într-un moment liniștit.",
	N0_24_0_NEWS_W = "După o actualizare, o fereastră îți spune ce s-a schimbat. Se deschide o dată, niciodată în luptă sau într-o instanță.",
	N0_24_0_NEWS_1 = "Citește rezumatul și apasă pe un element ca să vezi mai mult.",
	N0_24_0_NEWS_2 = "O deschizi din nou cu butonul Noutăți de pe pagina Info.",
	N0_24_0_NEWS_3 = "O oprești cu comutatorul ei de pe pagina Funcții.",
	N0_24_0_GROUPPLACE_T = "Distanța grupului: alege locul",
	N0_24_0_GROUPPLACE_L = "Acum în bara de resurse; sau dedesubt, sau sus în dreapta.",
	N0_24_0_PLATESCALE_T = "Mărime liberă a barelor",
	N0_24_0_PLATESCALE_L = "De la jumătate la dublu, în cardul Plateswarden.",
	N0_24_0_LEVELS_T = "Nivelurile inamicilor în culori, ca în WoW",
	N0_24_0_LEVELS_L = "Gri, verde, galben, portocaliu, roșu și violet în vârf.",

	-- 0.23.1
	N0_23_1_TICKS_T = "Actualizările live merg din nou",
	N0_23_1_TICKS_L = "Plateswarden, proximitatea și înregistrările se actualizează iar.",
	N0_23_1_PLATES_T = "Plateswarden: insignă și marcaje",
	N0_23_1_PLATES_L = "Insignă rotundă, disc peste bare și marcajele de raid au revenit.",
	N0_23_1_FONTS_T = "Fonturile addonului",
	N0_23_1_FONTS_L = "Acum se încarcă: numele în coreeană și chineză ar trebui să apară.",
	N0_23_1_LASTFIGHT_T = "Ultima luptă rămâne",
	N0_23_1_LASTFIGHT_L = "Ferestrele îi păstrează datele până începe lupta următoare.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "Un comutator pentru fiecare funcție",
	N0_23_0_FEATURES_L = "Oprește ce nu folosești: nimic din ce ai salvat nu se pierde.",
	N0_23_0_FEATURES_W = "Fiecare funcție are comutatorul ei. Una oprită nu desenează nimic și nu ia timp. Ce ai salvat rămâne.",
	N0_23_0_FEATURES_1 = "Deschide fereastra de setări, apoi pagina Funcții.",
	N0_23_0_FEATURES_2 = "Oprește o funcție cu comutatorul ei și pornește-o din nou oricând.",
	N0_23_0_FEATURES_3 = "Un comutator estompat spune de ce nu poate fi folosit.",
	N0_23_0_ANNOUNCE_T = "Anunț CC",
	N0_23_0_ANNOUNCE_L = "Opțional: rămâne oprit până îl pornești.",
	N0_23_0_ANNOUNCE_W = "Un mesaj în chatul grupului sau al raidului pentru fiecare CC pe care îl primești, dacă jocul îl comunică addonului. Îl citesc ceilalți.",
	N0_23_0_ANNOUNCE_1 = "Bifează „Anunță grupul când primesc un CC”.",
	N0_23_0_ANNOUNCE_2 = "Alege canalul: „Grup sau raid” sau „Spune” (doar în instanțe).",
	N0_23_0_ANNOUNCE_3 = "Mai multe detalii se adaugă doar unde jocul le lasă citite.",
	N0_23_0_POOL_T = "Alertă: daune sub picioare",
	N0_23_0_POOL_L = "Oprită până o pornești. O presupunere, nu o detecție.",
} end)
