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

	-- 1.0.0
	N1_0_0_V1_T = "Wersja 1.0.0: wszystkie funkcje",
	N1_0_0_V1_L = "Każda funkcja jest w addonie. Niektóre nie były jeszcze testowane w grze.",
	N1_0_0_TIMETOPULL_T = "Czas do przejęcia, w Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "Przewidywanie: kiedy mob może zmienić właściciela, do 10 s.",
	N1_0_0_PREAGGRO_T = "Licz wrogów przed pullem",
	N1_0_0_PREAGGRO_L = "Przypuszczenie, wyłączone, dopóki go nie włączysz w Dungeon Focus.",
	N1_0_0_COACHFLEE_T = "Sygnał: może uciec",
	N1_0_0_COACHFLEE_L = "Na razie milczy: czeka na sprawdzenie w grze.",

	-- 0.24.0
	N0_24_0_NEWS_T = "Nowości po aktualizacji",
	N0_24_0_NEWS_L = "Pokazywane raz po aktualizacji, w spokojnej chwili.",
	N0_24_0_NEWS_W = "Po aktualizacji okno mówi, co się zmieniło. Otwiera się raz, nigdy w walce ani w instancji.",
	N0_24_0_NEWS_1 = "Przeczytaj podsumowanie i kliknij pozycję, by zobaczyć więcej.",
	N0_24_0_NEWS_2 = "Otwórz je znów przyciskiem Nowości na stronie Info.",
	N0_24_0_NEWS_3 = "Wyłącz je przełącznikiem na stronie Funkcje.",
	N0_24_0_GROUPPLACE_T = "Odległość grupy: wybierz miejsce",
	N0_24_0_GROUPPLACE_L = "Teraz w pasku zasobu; albo pod ramką, albo u góry po prawej.",
	N0_24_0_PLATESCALE_T = "Dowolny rozmiar pasków",
	N0_24_0_PLATESCALE_L = "Od połowy do dwukrotności, na karcie Plateswarden.",
	N0_24_0_LEVELS_T = "Poziomy wrogów w kolorach jak w WoW",
	N0_24_0_LEVELS_L = "Szary, zielony, żółty, pomarańczowy, czerwony i na szczycie fiolet.",

} end)
