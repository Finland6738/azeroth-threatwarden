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

	-- 1.2.0
	N1_2_0_REPORTS_T = "I report hanno la loro finestra",
	N1_2_0_REPORTS_L = "Il Monitor resta aperto accanto. Ogni scontro è una riga.",
	N1_2_0_REPORTS_W = "Gli scontri registrati sono in una tabella, in una finestra accanto al Monitor. La nuova finestra non è ancora provata nel gioco.",
	N1_2_0_REPORTS_1 = "Quattro icone su ogni riga: apri, replay, esporta, elimina.",
	N1_2_0_REPORTS_2 = "Clicca il nome di una colonna per ordinare.",
	N1_2_0_REPORTS_3 = "Elimina tutte… toglie ogni registrazione, dopo una domanda.",
	N1_2_0_ESC_T = "Esc chiude una finestra alla volta",
	N1_2_0_ESC_L = "Prima l'ultima aperta, non più tutte insieme.",
	N1_2_0_PLACES_T = "Analytics per luogo",
	N1_2_0_PLACES_L = "Se il gioco nasconde i nomi dei nemici, gli scontri vanno per luogo.",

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

} end)
