-- Finnish news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("fiFI", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Uutuudet",
	NEWS_SUMMARY = "Yhteenveto",
	NEWS_SKIPPED = "Ohitetut versiot:",
	NEWS_OTHERS = "Muut versiot:",
	NEWS_OPEN = "Avaa asetus",
	NEWS_TIP_CLOSE = "Sulje",
	NEWS_TIP_BACK = "Takaisin",
	NEWS_TIP_NEXT = "Seuraava",
	NEWS_TIP_DONE = "Valmis",

	-- 0.24.0
	N0_24_0_NEWS_T = "Uutuudet päivityksen jälkeen",
	N0_24_0_NEWS_L = "Näytetään kerran päivityksen jälkeen, rauhallisella hetkellä.",
	N0_24_0_NEWS_W = "Päivityksen jälkeen ikkuna kertoo, mikä muuttui. Se avautuu kerran, ei koskaan taistelussa eikä instanssissa.",
	N0_24_0_NEWS_1 = "Lue yhteenveto ja napsauta kohtaa nähdäksesi lisää.",
	N0_24_0_NEWS_2 = "Avaa se uudelleen Tietoja-sivun Uutuudet-painikkeella.",
	N0_24_0_NEWS_3 = "Sammuta se Toiminnot-sivun kytkimellä.",
	N0_24_0_GROUPPLACE_T = "Ryhmän etäisyys: valitse paikka",
	N0_24_0_GROUPPLACE_L = "Nyt resurssipalkissa; tai alla tai oikealla ylhäällä.",
	N0_24_0_PLATESCALE_T = "Nimikilpien vapaa koko",
	N0_24_0_PLATESCALE_L = "Puolesta kaksinkertaiseen, Plateswarden-kortissa.",
	N0_24_0_LEVELS_T = "Vihollisten tasot väreinä kuten WoWissa",
	N0_24_0_LEVELS_L = "Harmaa, vihreä, keltainen, oranssi, punainen ja ylimpänä violetti.",

	-- 0.23.1
	N0_23_1_TICKS_T = "Reaaliaikaiset päivitykset toimivat taas",
	N0_23_1_TICKS_L = "Plateswarden, läheisyys ja tallenteet päivittyvät taas.",
	N0_23_1_PLATES_T = "Plateswarden: merkki ja tunnisteet",
	N0_23_1_PLATES_L = "Pyöreä merkki, kiekko palkkien päällä ja raid-merkit ovat takaisin.",
	N0_23_1_FONTS_T = "Lisäosan omat fontit",
	N0_23_1_FONTS_L = "Ne latautuvat nyt: korean- ja kiinankieliset nimet pitäisi näkyä.",
	N0_23_1_LASTFIGHT_T = "Viimeisin taistelu säilyy",
	N0_23_1_LASTFIGHT_L = "Ikkunat pitävät sen tiedot, kunnes seuraava taistelu alkaa.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "Kytkin jokaiselle toiminnolle",
	N0_23_0_FEATURES_L = "Sammuta, mitä et käytä: mitään tallennettua ei häviä.",
	N0_23_0_FEATURES_W = "Jokaisella toiminnolla on oma kytkimensä. Sammutettu ei piirrä mitään eikä kuluta aikaa. Tallennettu säilyy.",
	N0_23_0_FEATURES_1 = "Avaa asetusikkuna ja sitten Toiminnot-sivu.",
	N0_23_0_FEATURES_2 = "Sammuta toiminto sen kytkimellä ja kytke takaisin milloin vain.",
	N0_23_0_FEATURES_3 = "Himmennetty kytkin kertoo, miksi sitä ei voi käyttää.",
	N0_23_0_ANNOUNCE_T = "CC-ilmoitus",
	N0_23_0_ANNOUNCE_L = "Valinnainen: pysyy pois päältä, kunnes kytket sen.",
	N0_23_0_ANNOUNCE_W = "Yksi chat-viesti ryhmälle tai raidille jokaisesta CC:stä, jos peli kertoo siitä lisäosalle. Muut voivat lukea sen.",
	N0_23_0_ANNOUNCE_1 = "Valitse \"Kerro ryhmälle, kun joudun CC:n alle\".",
	N0_23_0_ANNOUNCE_2 = "Valitse kanava: \"Ryhmä tai raidi\" tai \"Sano\" (vain instansseissa).",
	N0_23_0_ANNOUNCE_3 = "Lisätietoja tulee vain siellä, missä peli antaa lukea ne.",
	N0_23_0_POOL_T = "Varoitus: vahinkoa jalkojen alla",
	N0_23_0_POOL_L = "Pois päältä, kunnes kytket sen. Arvaus, ei havainto.",
} end)
