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

	-- 1.0.0
	N1_0_0_V1_T = "Versiunea 1.0.0: toate funcțiile",
	N1_0_0_V1_L = "Fiecare funcție e în addon. Unele nu au fost încă încercate în joc.",
	N1_0_0_TIMETOPULL_T = "Timp până la preluare, în Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "O predicție: când își poate schimba un mob stăpânul, până la 10 s.",
	N1_0_0_PREAGGRO_T = "Numără inamicii înainte de un pull",
	N1_0_0_PREAGGRO_L = "O presupunere, oprită până o pornești în Dungeon Focus.",
	N1_0_0_COACHFLEE_T = "Semnal: poate fugi",
	N1_0_0_COACHFLEE_L = "Tace deocamdată: așteaptă o verificare în joc.",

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

} end)
