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

	-- 1.0.0
	N1_0_0_V1_T = "1.0.0-s verzió: minden funkció",
	N1_0_0_V1_L = "Minden funkció benne van az addonban. Néhányat még nem próbáltunk ki a játékban.",
	N1_0_0_TIMETOPULL_T = "Átvételig hátralévő idő, a Dungeon Focusban",
	N1_0_0_TIMETOPULL_L = "Előrejelzés: mikor cserélhet gazdát egy mob, legfeljebb 10 mp.",
	N1_0_0_PREAGGRO_T = "Ellenségek számlálása pull előtt",
	N1_0_0_PREAGGRO_L = "Feltevés, addig ki van kapcsolva, amíg be nem kapcsolod a Dungeon Focusban.",
	N1_0_0_COACHFLEE_T = "Jelzés: elfuthat",
	N1_0_0_COACHFLEE_L = "Egyelőre hallgat: játékbeli ellenőrzésre vár.",

	-- 0.24.0
	N0_24_0_NEWS_T = "Újdonságok frissítés után",
	N0_24_0_NEWS_L = "Frissítés után egyszer jelenik meg, egy nyugodt pillanatban.",
	N0_24_0_NEWS_W = "Frissítés után egy ablak megmondja, mi változott. Egyszer nyílik meg, soha harc közben vagy példányban.",
	N0_24_0_NEWS_1 = "Olvasd el az összefoglalót, és kattints egy elemre a részletekért.",
	N0_24_0_NEWS_2 = "Újra megnyithatod a(z) Info oldal Újdonságok gombjával.",
	N0_24_0_NEWS_3 = "A(z) Funkciók oldalon a kapcsolójával kikapcsolhatod.",
	N0_24_0_GROUPPLACE_T = "Csapat távolsága: válassz helyet",
	N0_24_0_GROUPPLACE_L = "Mostantól az erőforrássávban; vagy alatta, vagy jobbra fent.",
	N0_24_0_PLATESCALE_T = "Szabad méret a névtábláknak",
	N0_24_0_PLATESCALE_L = "Féltől a duplájáig, a Plateswarden kártyán.",
	N0_24_0_LEVELS_T = "Ellenségek szintje színesen, mint a WoW-ban",
	N0_24_0_LEVELS_L = "Szürke, zöld, sárga, narancs, piros és legfelül lila.",

} end)
