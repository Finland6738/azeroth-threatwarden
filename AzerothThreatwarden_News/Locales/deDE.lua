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

	-- 1.3.0
	N1_3_0_LEGEND_T = "Eine Legende im Spiel",
	N1_3_0_LEGEND_L = "Was jede Farbe, jedes Symbol und jedes Zeichen heißt.",
	N1_3_0_LEGEND_W = "Eine Seite der Einstellungen zeigt jedes mit einem Bild, nur für das, was du eingeschaltet hast. Noch nicht im Spiel getestet.",
	N1_3_0_LEGEND_1 = "Öffne die Einstellungen, dann die Seite Legende.",
	N1_3_0_LEGEND_2 = "Oder schreibe /atw legend in den Chat.",
	N1_3_0_WARD_T = "Wache, der Zustand des Tanks",
	N1_3_0_WARD_L = "Wer ohne Tank zu sein einen Gegner hält, liest jetzt Gefahr.",
	N1_3_0_WARD_W = "Ein Tank, der einen Gegner mit Abstand hält, liest Wache statt Sicher, mit Magnet und eigener Farbe. Noch nicht im Spiel getestet.",
	N1_3_0_WARD_1 = "Stelle die Tank-Rolle ein, sonst ist Halten Gefahr.",
	N1_3_0_WARD_2 = "Allein ist einen Gegner halten Gefahr, mit oder ohne Tank-Rolle.",
	N1_3_0_WARD_3 = "Hält dein Begleiter ihn und die Gruppe hat keinen Tank, bleibt es Sicher.",
	N1_3_0_PLATES_T = "Plaketten bleiben die des Addons",
	N1_3_0_PLATES_L = "Die des Spiels sollten im Kampf nicht zurückkommen. Noch ungetestet.",

	-- 1.2.0
	N1_2_0_REPORTS_T = "Berichte haben ein eigenes Fenster",
	N1_2_0_REPORTS_L = "Der Monitor bleibt daneben offen. Jeder Kampf ist eine Zeile.",
	N1_2_0_REPORTS_W = "Deine aufgezeichneten Kämpfe stehen in einer Tabelle, in einem Fenster neben dem Monitor. Das neue Fenster ist noch nicht im Spiel getestet.",
	N1_2_0_REPORTS_1 = "Vier Symbole je Zeile: öffnen, Replay, exportieren, löschen.",
	N1_2_0_REPORTS_2 = "Klicke auf einen Spaltennamen, um danach zu sortieren.",
	N1_2_0_REPORTS_3 = "Alle löschen… entfernt jede Aufzeichnung, nach einer Frage.",
	N1_2_0_ESC_T = "Esc schließt ein Fenster nach dem anderen",
	N1_2_0_ESC_L = "Zuerst das zuletzt geöffnete, nicht mehr alle auf einmal.",
	N1_2_0_PLACES_T = "Analytics nach Ort",
	N1_2_0_PLACES_L = "Verbirgt das Spiel die Gegnernamen, werden Kämpfe nach Ort geordnet.",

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

} end)
