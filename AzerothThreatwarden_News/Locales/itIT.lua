-- Italian news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Read and approved by the owner on 2026-12-21, those of 1.1.0 on 2026-12-26 (SPEC-08 LOC-08), so LANGUAGE_REVIEW is "reviewed"; a correction is welcome in a pull
-- request. The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("itIT", {
	LANGUAGE_REVIEW = "reviewed",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Novità",
	NEWS_SUMMARY = "Riepilogo",
	NEWS_SKIPPED = "Versioni saltate:",
	NEWS_OTHERS = "Altre versioni:",
	NEWS_OPEN = "Apri l'impostazione",
	NEWS_TIP_CLOSE = "Chiudi",
	NEWS_TIP_BACK = "Indietro",
	NEWS_TIP_NEXT = "Avanti",
	NEWS_TIP_DONE = "Fine",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Il lancio si può interrompere?",
	N1_1_0_CASTBAR_L = "Sulle targhe lo dicono un colore e un simbolo.",
	N1_1_0_CASTBAR_W = "La barra di cast delle targhe di Plateswarden lo dice con un colore e un simbolo, se il gioco lo rivela. Non ancora provato nel gioco.",
	N1_1_0_CASTBAR_1 = "Blu, una mano: si può interrompere.",
	N1_1_0_CASTBAR_2 = "Gialla, un cronometro: si può, ma la tua abilità non è pronta.",
	N1_1_0_CASTBAR_3 = "Grigia, un lucchetto: non si può. Viola, un punto di domanda: non si sa.",
	N1_1_0_COACHMAY_T = "Interrompi? quando nessuno lo sa",
	N1_1_0_COACHMAY_L = "Il Coach non dice più che puoi interrompere quando non si sa.",
	N1_1_0_TOOLTIPS_T = "I tooltip nei colori del tema",
	N1_1_0_TOOLTIPS_L = "Tutti quelli dell'addon, anche quello del pulsante sulla minimappa.",

	-- 1.0.0
	N1_0_0_V1_T = "Versione 1.0.0: tutte le funzioni",
	N1_0_0_V1_L = "Ogni funzione è nell'addon. Alcune non sono ancora provate nel gioco.",
	N1_0_0_TIMETOPULL_T = "Tempo al pull, in Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "Una previsione: quando un mob potrebbe cambiare mani, fino a 10 s.",
	N1_0_0_PREAGGRO_T = "Contare i nemici prima di un pull",
	N1_0_0_PREAGGRO_L = "Un'ipotesi, spenta finché non la accendi in Dungeon Focus.",
	N1_0_0_COACHFLEE_T = "Segnale: potrebbe fuggire",
	N1_0_0_COACHFLEE_L = "Per ora tace: aspetta una prova nel gioco.",

	-- 0.24.0
	N0_24_0_NEWS_T = "Le novità, dopo un aggiornamento",
	N0_24_0_NEWS_L = "Una volta dopo l'aggiornamento, in un momento tranquillo.",
	N0_24_0_NEWS_W = "Dopo un aggiornamento una finestra ti dice che cosa è cambiato. Si apre una volta, mai in combattimento né in un'istanza.",
	N0_24_0_NEWS_1 = "Leggi il riepilogo e clicca una novità per saperne di più.",
	N0_24_0_NEWS_2 = "Riaprila con il pulsante Novità della pagina Info.",
	N0_24_0_NEWS_3 = "Spegnila con il suo interruttore nella pagina Funzioni.",
	N0_24_0_GROUPPLACE_T = "Distanza del gruppo: scegli dove",
	N0_24_0_GROUPPLACE_L = "Ora nella barra delle risorse; o sotto, o in alto a destra.",
	N0_24_0_PLATESCALE_T = "Grandezza libera per le targhe",
	N0_24_0_PLATESCALE_L = "Da metà al doppio, nella card Plateswarden.",
	N0_24_0_LEVELS_T = "Livelli dei mob colorati, come in WoW",
	N0_24_0_LEVELS_L = "Grigio, verde, giallo, arancio, rosso e viola in cima.",

} end)
