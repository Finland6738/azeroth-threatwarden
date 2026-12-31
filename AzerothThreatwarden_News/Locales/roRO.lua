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

	-- 1.3.0
	N1_3_0_LEGEND_T = "O legendă în joc",
	N1_3_0_LEGEND_L = "Ce înseamnă fiecare culoare, pictogramă și semn.",
	N1_3_0_LEGEND_W = "O pagină din Setări le arată cu o imagine, doar pentru ce ai pornit. Încă neîncercat în joc.",
	N1_3_0_LEGEND_1 = "Deschide Setări, apoi pagina Legendă.",
	N1_3_0_LEGEND_2 = "Sau scrie /atw legend în chat.",
	N1_3_0_WARD_T = "Gardă, starea tankului",
	N1_3_0_WARD_L = "A ține un inamic fără să fii tank înseamnă acum Pericol.",
	N1_3_0_WARD_W = "Un tank care ține un inamic cu marjă vede Gardă în loc de Sigur, cu un magnet și o culoare proprie. Încă neîncercat în joc.",
	N1_3_0_WARD_1 = "Alege rolul de tank, altfel a ține un inamic e Pericol.",
	N1_3_0_WARD_2 = "Singur, a ține un inamic e Pericol, tank sau nu.",
	N1_3_0_WARD_3 = "Dacă îl ține animalul tău și grupul nu are tank, e Sigur.",
	N1_3_0_PLATES_T = "Rămân barele addonului",
	N1_3_0_PLATES_L = "Cele ale jocului n-ar trebui să revină în luptă. Neîncercat.",

	-- 1.2.0
	N1_2_0_REPORTS_T = "Rapoartele au fereastra lor",
	N1_2_0_REPORTS_L = "Monitorul rămâne deschis alături. Fiecare luptă e un rând.",
	N1_2_0_REPORTS_W = "Luptele înregistrate sunt într-un tabel, într-o fereastră lângă Monitor. Fereastra nouă nu a fost încă încercată în joc.",
	N1_2_0_REPORTS_1 = "Patru pictograme pe rând: deschide, reluare, export, șterge.",
	N1_2_0_REPORTS_2 = "Fă clic pe numele unei coloane ca să sortezi.",
	N1_2_0_REPORTS_3 = "Șterge tot… elimină fiecare înregistrare, după o întrebare.",
	N1_2_0_ESC_T = "Esc închide câte o fereastră",
	N1_2_0_ESC_L = "Întâi ultima deschisă, nu toate deodată.",
	N1_2_0_PLACES_T = "Analiză după loc",
	N1_2_0_PLACES_L = "Când jocul ascunde numele inamicilor, luptele sunt grupate după loc.",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Poate fi întreruptă vraja?",
	N1_1_0_CASTBAR_L = "Pe bare o spun o culoare și un simbol.",
	N1_1_0_CASTBAR_W = "Bara de vrajă de pe barele Plateswarden o spune cu o culoare și un simbol, dacă jocul o arată. Încă neîncercat în joc.",
	N1_1_0_CASTBAR_1 = "Albastră, o mână: poate fi întreruptă.",
	N1_1_0_CASTBAR_2 = "Galbenă, un cronometru: poate fi, dar abilitatea ta nu e pregătită.",
	N1_1_0_CASTBAR_3 = "Gri, un lacăt: nu poate fi. Violetă, un semn de întrebare: nu se știe.",
	N1_1_0_COACHMAY_T = "Întrerupi? când nimeni nu știe",
	N1_1_0_COACHMAY_L = "Coach nu mai spune că poți întrerupe când nu se știe.",
	N1_1_0_TOOLTIPS_T = "Tooltip-uri în culorile temei",
	N1_1_0_TOOLTIPS_L = "Toate tooltip-urile addonului, și al butonului de lângă minihartă.",

} end)
