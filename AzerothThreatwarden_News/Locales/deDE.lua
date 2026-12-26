-- German news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("deDE", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Neuigkeiten",
	NEWS_SUMMARY = "Übersicht",
	NEWS_SKIPPED = "Übersprungene Versionen:",
	NEWS_OTHERS = "Andere Versionen:",
	NEWS_OPEN = "Einstellung öffnen",
	NEWS_TIP_CLOSE = "Schließen",
	NEWS_TIP_BACK = "Zurück",
	NEWS_TIP_NEXT = "Weiter",
	NEWS_TIP_DONE = "Fertig",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Kann der Zauber unterbrochen werden?",
	N1_1_0_CASTBAR_L = "Auf den Namensplaketten zeigen es eine Farbe und ein Symbol.",
	N1_1_0_CASTBAR_W = "Die Zauberleiste der Namensplaketten von Plateswarden zeigt es mit einer Farbe und einem Symbol, wenn das Spiel es verrät. Noch nicht im Spiel getestet.",
	N1_1_0_CASTBAR_1 = "Blau, eine Hand: Er kann unterbrochen werden.",
	N1_1_0_CASTBAR_2 = "Gelb, eine Stoppuhr: Er kann es, aber deine Fähigkeit ist nicht bereit.",
	N1_1_0_CASTBAR_3 = "Grau, ein Schloss: Er kann es nicht. Lila, ein Fragezeichen: nicht bekannt.",
	N1_1_0_COACHMAY_T = "Unterbrechen? wenn es niemand weiß",
	N1_1_0_COACHMAY_L = "Der Coach sagt nicht mehr, dass du es kannst, wenn es nicht bekannt ist.",
	N1_1_0_TOOLTIPS_T = "Tooltips in den Farben des Themas",
	N1_1_0_TOOLTIPS_L = "Alle Tooltips des Addons, auch der des Minikartenknopfs.",

	-- 1.0.0
	N1_0_0_V1_T = "Version 1.0.0: alle Funktionen",
	N1_0_0_V1_L = "Jede Funktion ist im Addon. Einige sind im Spiel noch nicht getestet.",
	N1_0_0_TIMETOPULL_T = "Zeit bis zum Pull, in Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "Eine Vorhersage: wann ein Mob den Halter wechseln kann, bis 10 s.",
	N1_0_0_PREAGGRO_T = "Feinde vor einem Pull zählen",
	N1_0_0_PREAGGRO_L = "Eine Vermutung, aus, bis du sie in Dungeon Focus einschaltest.",
	N1_0_0_COACHFLEE_T = "Signal: könnte fliehen",
	N1_0_0_COACHFLEE_L = "Vorerst still: Es wartet auf eine Prüfung im Spiel.",

	-- 0.24.0
	N0_24_0_NEWS_T = "Neuigkeiten nach einem Update",
	N0_24_0_NEWS_L = "Einmal nach dem Update, in einem ruhigen Moment.",
	N0_24_0_NEWS_W = "Nach einem Update zeigt dir ein Fenster, was sich geändert hat. Es öffnet sich einmal, nie im Kampf und nie in einer Instanz.",
	N0_24_0_NEWS_1 = "Lies die Übersicht und klicke auf einen Punkt für mehr.",
	N0_24_0_NEWS_2 = "Öffne es wieder mit der Schaltfläche Neuigkeiten auf der Seite Info.",
	N0_24_0_NEWS_3 = "Schalte es mit seinem Schalter auf der Seite Funktionen aus.",
	N0_24_0_GROUPPLACE_T = "Gruppenentfernung: Ort wählbar",
	N0_24_0_GROUPPLACE_L = "Jetzt in der Ressourcenleiste; oder darunter oder oben rechts.",
	N0_24_0_PLATESCALE_T = "Freie Größe der Namensplaketten",
	N0_24_0_PLATESCALE_L = "Von halb bis doppelt, auf der Karte Plateswarden.",
	N0_24_0_LEVELS_T = "Gegnerstufen in Farbe wie in WoW",
	N0_24_0_LEVELS_L = "Grau, Grün, Gelb, Orange, Rot und ganz oben Lila.",

} end)
