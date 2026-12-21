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

	-- 0.23.1
	N0_23_1_TICKS_T = "Live-Updates funktionieren wieder",
	N0_23_1_TICKS_L = "Plateswarden, Nähe und Aufzeichnungen aktualisieren sich wieder.",
	N0_23_1_PLATES_T = "Plateswarden: Abzeichen und Markierungen",
	N0_23_1_PLATES_L = "Rundes Abzeichen, Scheibe über den Balken, Schlachtzugsmarkierungen zurück.",
	N0_23_1_FONTS_T = "Die Schriften des Addons",
	N0_23_1_FONTS_L = "Sie laden jetzt: Namen auf Koreanisch und Chinesisch sollten erscheinen.",
	N0_23_1_LASTFIGHT_T = "Der letzte Kampf bleibt",
	N0_23_1_LASTFIGHT_L = "Die Fenster behalten seine Daten, bis der nächste Kampf beginnt.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "Ein Schalter für jede Funktion",
	N0_23_0_FEATURES_L = "Schalte aus, was du nicht nutzt: nichts Gespeichertes geht verloren.",
	N0_23_0_FEATURES_W = "Jede Funktion hat ihren Schalter. Eine ausgeschaltete zeichnet nichts und braucht keine Zeit. Was du gespeichert hast, bleibt.",
	N0_23_0_FEATURES_1 = "Öffne das Einstellungsfenster und dann die Seite Funktionen.",
	N0_23_0_FEATURES_2 = "Schalte eine Funktion mit ihrem Schalter aus und jederzeit wieder ein.",
	N0_23_0_FEATURES_3 = "Ein abgeblendeter Schalter sagt, warum er nicht nutzbar ist.",
	N0_23_0_ANNOUNCE_T = "CC-Ansage",
	N0_23_0_ANNOUNCE_L = "Optional: bleibt aus, bis du es einschaltest.",
	N0_23_0_ANNOUNCE_W = "Eine Chatnachricht an Gruppe oder Raid für jeden CC, den du abbekommst, wenn das Spiel es dem Addon mitteilt. Andere lesen sie.",
	N0_23_0_ANNOUNCE_1 = "Setze den Haken bei \"Meiner Gruppe sagen, wenn ich unter CC stehe\".",
	N0_23_0_ANNOUNCE_2 = "Wähle den Kanal: \"Gruppe oder Raid\" oder \"Sagen\" (nur in Instanzen).",
	N0_23_0_ANNOUNCE_3 = "Weitere Details kommen nur dazu, wo das Spiel sie lesen lässt.",
	N0_23_0_POOL_T = "Warnung: Schaden unter deinen Füßen",
	N0_23_0_POOL_L = "Aus, bis du es einschaltest. Eine Vermutung, keine Erkennung.",
} end)
