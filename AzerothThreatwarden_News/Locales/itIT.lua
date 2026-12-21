-- Italian news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Read and approved by the owner on 2026-12-21 (SPEC-08 LOC-08), so LANGUAGE_REVIEW is "reviewed"; a correction is welcome in a pull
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

	-- 0.24.0
	N0_24_0_NEWS_T = "Le novità, dopo un aggiornamento",
	N0_24_0_NEWS_L = "Una volta dopo l'aggiornamento, in un momento tranquillo.",
	N0_24_0_NEWS_W = "Dopo un aggiornamento una finestra ti dice che cosa è cambiato. Si apre una volta, mai in combattimento né in un'istanza.",
	N0_24_0_NEWS_1 = "Leggi il riepilogo e clicca una novità per saperne di più.",
	N0_24_0_NEWS_2 = "Riaprila con il pulsante Novità della pagina Info.",
	N0_24_0_NEWS_3 = "Spegnila con il suo interruttore nella pagina Funzioni.",
	-- The next six texts (the group labels' place, the plates' scale and the coloured levels, 2026-12-21) have not been read by the owner yet.
	N0_24_0_GROUPPLACE_T = "Distanza del gruppo: scegli dove",
	N0_24_0_GROUPPLACE_L = "Ora nella barra delle risorse; o sotto, o in alto a destra.",
	N0_24_0_PLATESCALE_T = "Grandezza libera per le targhe",
	N0_24_0_PLATESCALE_L = "Da metà al doppio, nella card Plateswarden.",
	N0_24_0_LEVELS_T = "Livelli dei mob colorati, come in WoW",
	N0_24_0_LEVELS_L = "Grigio, verde, giallo, arancio, rosso e viola in cima.",

	-- 0.23.1
	N0_23_1_TICKS_T = "Gli aggiornamenti tornano a funzionare",
	N0_23_1_TICKS_L = "Plateswarden, prossimità e registrazioni si aggiornano di nuovo.",
	N0_23_1_PLATES_T = "Plateswarden: distintivo e marcatori",
	N0_23_1_PLATES_L = "Distintivo rotondo, disco sopra le barre, marcatori del raid di nuovo visibili.",
	N0_23_1_FONTS_T = "I caratteri dell'addon",
	N0_23_1_FONTS_L = "Ora si caricano: i nomi in coreano e cinese dovrebbero comparire.",
	N0_23_1_LASTFIGHT_T = "L'ultimo scontro resta",
	N0_23_1_LASTFIGHT_L = "Le finestre ne tengono i dati fino all'inizio del prossimo scontro.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "Un interruttore per ogni funzione",
	N0_23_0_FEATURES_L = "Spegni ciò che non usi: nulla di ciò che hai salvato va perso.",
	N0_23_0_FEATURES_W = "Ogni funzione ha il suo interruttore. Una spenta non disegna nulla e non usa tempo. Ciò che hai salvato resta.",
	N0_23_0_FEATURES_1 = "Apri la finestra delle impostazioni, poi la pagina Funzioni.",
	N0_23_0_FEATURES_2 = "Spegni una funzione con il suo interruttore e riaccendila quando vuoi.",
	N0_23_0_FEATURES_3 = "Un interruttore attenuato dice perché non si può usare.",
	N0_23_0_ANNOUNCE_T = "Annuncio dei CC",
	N0_23_0_ANNOUNCE_L = "Facoltativo: resta spento finché non lo accendi.",
	N0_23_0_ANNOUNCE_W = "Un messaggio in chat al gruppo o al raid per ogni CC che subisci, se il gioco lo fa sapere all'addon. Lo leggono gli altri.",
	N0_23_0_ANNOUNCE_1 = "Spunta «Avvisa il gruppo quando subisco un CC».",
	N0_23_0_ANNOUNCE_2 = "Scegli il canale: «Gruppo o raid» oppure «Dire» (solo nelle istanze).",
	N0_23_0_ANNOUNCE_3 = "Altri dettagli si aggiungono solo dove il gioco li lascia leggere.",
	N0_23_0_POOL_T = "Avviso: danni sotto i piedi",
	N0_23_0_POOL_L = "Spento finché non lo accendi. Un'ipotesi, non un rilevamento.",
} end)
