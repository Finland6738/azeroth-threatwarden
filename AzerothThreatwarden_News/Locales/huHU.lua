-- Hungarian news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("huHU", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Újdonságok",
	NEWS_SUMMARY = "Összefoglaló",
	NEWS_SKIPPED = "Kihagyott verziók:",
	NEWS_OTHERS = "Más verziók:",
	NEWS_OPEN = "Beállítás megnyitása",
	NEWS_TIP_CLOSE = "Bezárás",
	NEWS_TIP_BACK = "Vissza",
	NEWS_TIP_NEXT = "Tovább",
	NEWS_TIP_DONE = "Kész",

	-- 1.3.0
	N1_3_0_LEGEND_T = "Jelmagyarázat a játékban",
	N1_3_0_LEGEND_L = "Mit jelent minden szín, ikon és jel.",
	N1_3_0_LEGEND_W = "A Beállítások egy oldala képpel mutatja mindet, csak azt, amit bekapcsoltál. A játékban még nem próbáltuk ki.",
	N1_3_0_LEGEND_1 = "Nyisd meg a Beállításokat, majd a Jelmagyarázatot.",
	N1_3_0_LEGEND_2 = "Vagy írd be a csevegésbe: /atw legend.",
	N1_3_0_WARD_T = "Őrség, a tank állapota",
	N1_3_0_WARD_L = "Aki nem tankként tart ellenséget, most Veszélyt lát.",
	N1_3_0_WARD_W = "Az ellenséget előnnyel tartó tank Őrséget lát Biztonságos helyett, mágnessel és saját színnel. A játékban még nem próbáltuk ki.",
	N1_3_0_WARD_1 = "Állítsd be a tank szerepet, különben Veszélyt látsz.",
	N1_3_0_WARD_2 = "Egyedül ellenséget tartani Veszély, tankként is.",
	N1_3_0_WARD_3 = "Ha a kisállatod tartja, és nincs tank a csapatban, Biztonságos.",
	N1_3_0_PLATES_T = "Az addon névtáblái maradnak",
	N1_3_0_PLATES_L = "A játékéinak harcban nem kellene visszajönniük. Kipróbálatlan.",

	-- 1.2.0
	N1_2_0_REPORTS_T = "A jelentéseknek saját ablaka van",
	N1_2_0_REPORTS_L = "A Monitor nyitva marad mellette. Minden harc egy sor.",
	N1_2_0_REPORTS_W = "A felvett harcok egy táblázatban vannak, a Monitor melletti ablakban. Az új ablakot a játékban még nem próbáltuk ki.",
	N1_2_0_REPORTS_1 = "Négy ikon soronként: megnyitás, visszajátszás, export, törlés.",
	N1_2_0_REPORTS_2 = "Kattints egy oszlop nevére a rendezéshez.",
	N1_2_0_REPORTS_3 = "Összes törlése… minden felvételt töröl, egy kérdés után.",
	N1_2_0_ESC_T = "Az Esc egyszerre egy ablakot zár be",
	N1_2_0_ESC_L = "Először az utoljára nyitottat, nem mindet egyszerre.",
	N1_2_0_PLACES_T = "Elemzés helyek szerint",
	N1_2_0_PLACES_L = "Ha a játék elrejti az ellenfelek nevét, a harcok hely szerint állnak.",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Megszakítható a varázslás?",
	N1_1_0_CASTBAR_L = "A névtáblákon egy szín és egy jel mondja meg.",
	N1_1_0_CASTBAR_W = "A Plateswarden névtábláinak varázslási csíkja színnel és jellel mutatja, ha a játék elárulja. A játékban még nem próbáltuk ki.",
	N1_1_0_CASTBAR_1 = "Kék, egy kéz: megszakítható.",
	N1_1_0_CASTBAR_2 = "Sárga, egy stopper: megszakítható, de a képességed nem kész.",
	N1_1_0_CASTBAR_3 = "Szürke, egy lakat: nem szakítható meg. Lila, egy kérdőjel: nem ismert.",
	N1_1_0_COACHMAY_T = "Megszakítod? amikor senki sem tudja",
	N1_1_0_COACHMAY_L = "A Coach már nem mondja, hogy megszakíthatod, ha ez nem ismert.",
	N1_1_0_TOOLTIPS_T = "Tippek a téma színeiben",
	N1_1_0_TOOLTIPS_L = "Az addon minden tippje, a minitérkép melletti gombé is.",

} end)
