-- Polish news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("plPL", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Nowości",
	NEWS_SUMMARY = "Podsumowanie",
	NEWS_SKIPPED = "Pominięte wersje:",
	NEWS_OTHERS = "Inne wersje:",
	NEWS_OPEN = "Otwórz ustawienie",
	NEWS_TIP_CLOSE = "Zamknij",
	NEWS_TIP_BACK = "Wstecz",
	NEWS_TIP_NEXT = "Dalej",
	NEWS_TIP_DONE = "Gotowe",

	-- 1.3.0
	N1_3_0_LEGEND_T = "Legenda w grze",
	N1_3_0_LEGEND_L = "Co oznacza każdy kolor, ikona i znak.",
	N1_3_0_LEGEND_W = "Strona w Ustawieniach pokazuje je z obrazkiem, tylko dla tego, co masz włączone. Jeszcze nie sprawdzone w grze.",
	N1_3_0_LEGEND_1 = "Otwórz Ustawienia, potem stronę Legenda.",
	N1_3_0_LEGEND_2 = "Albo wpisz /atw legend na czacie.",
	N1_3_0_WARD_T = "Straż, stan tanka",
	N1_3_0_WARD_L = "Trzymanie wroga bez roli tanka to teraz Zagrożenie.",
	N1_3_0_WARD_W = "Tank, który trzyma wroga z zapasem, widzi Straż zamiast Bezpiecznie, z magnesem i własnym kolorem. Jeszcze nie sprawdzone w grze.",
	N1_3_0_WARD_1 = "Ustaw rolę tanka, inaczej trzymanie wroga to Zagrożenie.",
	N1_3_0_WARD_2 = "W pojedynkę trzymanie wroga to Zagrożenie, tank czy nie.",
	N1_3_0_WARD_3 = "Gdy trzyma go twój pupil, a w grupie nie ma tanka, jest Bezpiecznie.",
	N1_3_0_PLATES_T = "Zostają paski addonu",
	N1_3_0_PLATES_L = "Paski gry nie powinny wracać w walce. Jeszcze niesprawdzone.",

	-- 1.2.0
	N1_2_0_REPORTS_T = "Raporty mają własne okno",
	N1_2_0_REPORTS_L = "Monitor zostaje otwarty obok. Każda walka to wiersz.",
	N1_2_0_REPORTS_W = "Nagrane walki są w tabeli, w oknie obok Monitora. Nowe okno nie było jeszcze sprawdzone w grze.",
	N1_2_0_REPORTS_1 = "Cztery ikony w wierszu: otwórz, powtórka, eksport, usuń.",
	N1_2_0_REPORTS_2 = "Kliknij nazwę kolumny, aby posortować.",
	N1_2_0_REPORTS_3 = "Usuń wszystkie… kasuje każde nagranie, po jednym pytaniu.",
	N1_2_0_ESC_T = "Esc zamyka po jednym oknie",
	N1_2_0_ESC_L = "Najpierw ostatnio otwarte, już nie wszystkie naraz.",
	N1_2_0_PLACES_T = "Analityka według miejsca",
	N1_2_0_PLACES_L = "Gdy gra ukrywa nazwy wrogów, walki są grupowane według miejsca.",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Czy rzucanie można przerwać?",
	N1_1_0_CASTBAR_L = "Na paskach mówią o tym kolor i symbol.",
	N1_1_0_CASTBAR_W = "Pasek rzucania na paskach Plateswarden mówi o tym kolorem i symbolem, jeśli gra to ujawnia. Jeszcze nie sprawdzone w grze.",
	N1_1_0_CASTBAR_1 = "Niebieski, dłoń: można przerwać.",
	N1_1_0_CASTBAR_2 = "Żółty, stoper: można, ale twoja umiejętność nie jest gotowa.",
	N1_1_0_CASTBAR_3 = "Szary, kłódka: nie można. Fioletowy, znak zapytania: nie wiadomo.",
	N1_1_0_COACHMAY_T = "Przerwać? gdy nikt nie wie",
	N1_1_0_COACHMAY_L = "Coach nie mówi już, że możesz przerwać, gdy tego nie wiadomo.",
	N1_1_0_TOOLTIPS_T = "Podpowiedzi w kolorach motywu",
	N1_1_0_TOOLTIPS_L = "Wszystkie podpowiedzi addonu, także przycisku przy minimapie.",

} end)
