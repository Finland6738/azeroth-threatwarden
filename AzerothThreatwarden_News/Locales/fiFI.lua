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

	-- 1.3.0
	N1_3_0_LEGEND_T = "Selitteet pelin sisällä",
	N1_3_0_LEGEND_L = "Mitä jokainen väri, kuvake ja merkki tarkoittaa.",
	N1_3_0_LEGEND_W = "Asetusten sivu näyttää jokaisen kuvan kanssa, vain käytössä oleville toiminnoille. Ei vielä kokeiltu pelissä.",
	N1_3_0_LEGEND_1 = "Avaa Asetukset ja sitten sivu Selitteet.",
	N1_3_0_LEGEND_2 = "Tai kirjoita keskusteluun /atw legend.",
	N1_3_0_WARD_T = "Vartio, tankin tila",
	N1_3_0_WARD_L = "Vihollisen pitäminen olematta tankki on nyt Vaara.",
	N1_3_0_WARD_W = "Vihollista varalla pitävä tankki näkee Vartio eikä Turvassa, magneetin ja oman värin kera. Ei vielä kokeiltu pelissä.",
	N1_3_0_WARD_1 = "Valitse tankin rooli, muuten pitäminen on Vaara.",
	N1_3_0_WARD_2 = "Yksin vihollisen pitäminen on Vaara, tankillekin.",
	N1_3_0_WARD_3 = "Jos lemmikki pitää sitä eikä ryhmässä ole tankkia, olet turvassa.",
	N1_3_0_PLATES_T = "Lisäosan nimikilvet pysyvät",
	N1_3_0_PLATES_L = "Pelin kilpien ei pitäisi palata taistelussa. Ei kokeiltu.",

	-- 1.2.0
	N1_2_0_REPORTS_T = "Raporteilla on oma ikkuna",
	N1_2_0_REPORTS_L = "Seuranta pysyy auki vieressä. Jokainen taistelu on rivi.",
	N1_2_0_REPORTS_W = "Tallennetut taistelut ovat taulukossa, ikkunassa Seurannan vieressä. Uutta ikkunaa ei ole vielä kokeiltu pelissä.",
	N1_2_0_REPORTS_1 = "Neljä kuvaketta rivillä: avaa, toisto, vienti, poista.",
	N1_2_0_REPORTS_2 = "Lajittele napsauttamalla sarakkeen nimeä.",
	N1_2_0_REPORTS_3 = "Poista kaikki… poistaa joka tallenteen yhden kysymyksen jälkeen.",
	N1_2_0_ESC_T = "Esc sulkee yhden ikkunan kerrallaan",
	N1_2_0_ESC_L = "Viimeksi avattu ensin, ei enää kaikkia kerralla.",
	N1_2_0_PLACES_T = "Analyysi paikan mukaan",
	N1_2_0_PLACES_L = "Jos peli piilottaa vihollisten nimet, taistelut ryhmitellään paikan mukaan.",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Voiko loitsun keskeyttää?",
	N1_1_0_CASTBAR_L = "Nimikilvissä sen kertovat väri ja symboli.",
	N1_1_0_CASTBAR_W = "Plateswardenin nimikilpien loitsupalkki kertoo sen värillä ja symbolilla, jos peli paljastaa sen. Ei vielä kokeiltu pelissä.",
	N1_1_0_CASTBAR_1 = "Sininen, käsi: sen voi keskeyttää.",
	N1_1_0_CASTBAR_2 = "Keltainen, sekuntikello: voi, mutta kykysi ei ole valmis.",
	N1_1_0_CASTBAR_3 = "Harmaa, lukko: ei voi. Violetti, kysymysmerkki: ei tiedossa.",
	N1_1_0_COACHMAY_T = "Keskeytä? kun kukaan ei tiedä",
	N1_1_0_COACHMAY_L = "Coach ei enää sano, että voit keskeyttää, kun se ei ole tiedossa.",
	N1_1_0_TOOLTIPS_T = "Työkaluvihjeet teeman väreissä",
	N1_1_0_TOOLTIPS_L = "Kaikki lisäosan työkaluvihjeet, myös minikartan painikkeen.",

} end)
