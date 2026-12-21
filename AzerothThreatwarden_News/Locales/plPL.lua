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

	-- 0.23.1
	N0_23_1_TICKS_T = "Odświeżanie znów działa",
	N0_23_1_TICKS_L = "Plateswarden, bliskość i nagrania znów się aktualizują.",
	N0_23_1_PLATES_T = "Plateswarden: odznaka i znaczniki",
	N0_23_1_PLATES_L = "Okrągła odznaka, dysk nad paskami i znaczniki rajdu wróciły.",
	N0_23_1_FONTS_T = "Własne czcionki addonu",
	N0_23_1_FONTS_L = "Teraz się ładują: nazwy po koreańsku i chińsku powinny być widoczne.",
	N0_23_1_LASTFIGHT_T = "Ostatnia walka zostaje",
	N0_23_1_LASTFIGHT_L = "Okna zachowują jej dane do początku następnej walki.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "Przełącznik dla każdej funkcji",
	N0_23_0_FEATURES_L = "Wyłącz, czego nie używasz: nic z zapisanego nie zginie.",
	N0_23_0_FEATURES_W = "Każda funkcja ma swój przełącznik. Wyłączona niczego nie rysuje i nie zabiera czasu. Zapisane dane zostają.",
	N0_23_0_FEATURES_1 = "Otwórz okno ustawień, potem stronę Funkcje.",
	N0_23_0_FEATURES_2 = "Wyłącz funkcję jej przełącznikiem i włącz ją znów, kiedy chcesz.",
	N0_23_0_FEATURES_3 = "Przyciemniony przełącznik mówi, dlaczego nie można go użyć.",
	N0_23_0_ANNOUNCE_T = "Ogłoszenie CC",
	N0_23_0_ANNOUNCE_L = "Opcjonalne: wyłączone, dopóki go nie włączysz.",
	N0_23_0_ANNOUNCE_W = "Jedna wiadomość na czacie drużyny lub rajdu za każde CC, które dostajesz, jeśli gra powiadomi addon. Czytają ją inni.",
	N0_23_0_ANNOUNCE_1 = "Zaznacz \"Powiadom grupę, gdy dostanę CC\".",
	N0_23_0_ANNOUNCE_2 = "Wybierz kanał: \"Drużyna lub rajd\" lub \"Powiedz\" (tylko w instancjach).",
	N0_23_0_ANNOUNCE_3 = "Więcej szczegółów dochodzi tylko tam, gdzie gra pozwala je odczytać.",
	N0_23_0_POOL_T = "Alert: obrażenia pod nogami",
	N0_23_0_POOL_L = "Wyłączony, dopóki go nie włączysz. Przypuszczenie, nie wykrycie.",
} end)
