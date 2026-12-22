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

	-- 1.0.0
	N1_0_0_V1_T = "Versio 1.0.0: kaikki toiminnot",
	N1_0_0_V1_L = "Jokainen toiminto on lisäosassa. Joitakin ei ole vielä kokeiltu pelissä.",
	N1_0_0_TIMETOPULL_T = "Aika pulliin, Dungeon Focusissa",
	N1_0_0_TIMETOPULL_L = "Ennuste: milloin mobi voi vaihtaa pitäjää, enintään 10 s.",
	N1_0_0_PREAGGRO_T = "Laske viholliset ennen pullia",
	N1_0_0_PREAGGRO_L = "Arvaus, pois päältä, kunnes kytket sen Dungeon Focusissa.",
	N1_0_0_COACHFLEE_T = "Signaali: voi paeta",
	N1_0_0_COACHFLEE_L = "Toistaiseksi hiljaa: odottaa tarkistusta pelissä.",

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

} end)
