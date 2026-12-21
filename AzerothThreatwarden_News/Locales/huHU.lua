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

	-- 0.23.1
	N0_23_1_TICKS_T = "Az élő frissítések újra működnek",
	N0_23_1_TICKS_L = "A Plateswarden, a közelség és a felvételek újra frissülnek.",
	N0_23_1_PLATES_T = "Plateswarden: jelvény és jelölők",
	N0_23_1_PLATES_L = "Kerek jelvény, korong a sávok fölött, és a raidjelölők visszatértek.",
	N0_23_1_FONTS_T = "Az addon saját betűtípusai",
	N0_23_1_FONTS_L = "Most már betöltődnek: a koreai és kínai neveknek látszaniuk kell.",
	N0_23_1_LASTFIGHT_T = "Az utolsó harc megmarad",
	N0_23_1_LASTFIGHT_L = "Az ablakok megtartják az adatait a következő harc kezdetéig.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "Minden funkcióhoz egy kapcsoló",
	N0_23_0_FEATURES_L = "Kapcsold ki, amit nem használsz: a mentett adat nem vész el.",
	N0_23_0_FEATURES_W = "Minden funkciónak saját kapcsolója van. A kikapcsolt nem rajzol semmit és nem használ időt. A mentett adatok megmaradnak.",
	N0_23_0_FEATURES_1 = "Nyisd meg a beállítások ablakát, majd a(z) Funkciók oldalt.",
	N0_23_0_FEATURES_2 = "Kapcsolj ki egy funkciót a kapcsolójával, és bármikor kapcsold vissza.",
	N0_23_0_FEATURES_3 = "Az elhalványított kapcsoló megmondja, miért nem használható.",
	N0_23_0_ANNOUNCE_T = "CC bejelentése",
	N0_23_0_ANNOUNCE_L = "Opcionális: addig ki van kapcsolva, amíg be nem kapcsolod.",
	N0_23_0_ANNOUNCE_W = "Egy csevegőüzenet a csoportodnak vagy raidednek minden téged érő CC-ről, ha a játék tudatja az addonnal. Mások olvashatják.",
	N0_23_0_ANNOUNCE_1 = "Pipáld be: \"Szóljon a csoportomnak, ha CC ér\".",
	N0_23_0_ANNOUNCE_2 = "Válassz csatornát: \"Csoport vagy raid\" vagy \"Mondás\" (csak példányokban).",
	N0_23_0_ANNOUNCE_3 = "További részletek csak ott kerülnek bele, ahol a játék engedi olvasni.",
	N0_23_0_POOL_T = "Figyelmeztetés: sebzés a lábad alatt",
	N0_23_0_POOL_L = "Addig ki van kapcsolva, amíg be nem kapcsolod. Feltevés, nem észlelés.",
} end)
