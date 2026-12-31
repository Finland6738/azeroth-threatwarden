-- Italian news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Read and approved by the owner on 2026-12-21, those of 1.1.0 on 2026-12-26, of 1.2.0 on 2026-12-28 and of
-- 1.3.0 on 2026-12-31 (SPEC-08 LOC-08), so LANGUAGE_REVIEW is "reviewed"; a correction is welcome in a pull request. The names of the pages and options are the ones of this language's file in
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

	-- 1.3.0
	N1_3_0_LEGEND_T = "Una legenda nel gioco",
	N1_3_0_LEGEND_L = "Che cosa vuol dire ogni colore, icona e segno.",
	N1_3_0_LEGEND_W = "Una pagina delle Impostazioni li mostra con un disegno, solo per ciò che hai acceso. Non ancora provata nel gioco.",
	N1_3_0_LEGEND_1 = "Apri le Impostazioni, poi la pagina Legenda.",
	N1_3_0_LEGEND_2 = "Oppure scrivi /atw legend in chat.",
	N1_3_0_WARD_T = "Guardia, lo stato del tank",
	N1_3_0_WARD_L = "Chi tiene un nemico senza essere tank ora vede Pericolo.",
	N1_3_0_WARD_W = "Un tank che tiene un nemico con margine vede Guardia e non Sicuro, con una calamita e un colore suo. Non ancora provato nel gioco.",
	N1_3_0_WARD_1 = "Imposta il ruolo di tank: senza, tenere un nemico è Pericolo.",
	N1_3_0_WARD_2 = "Da solo, tenere un nemico è Pericolo, tank o no.",
	N1_3_0_WARD_3 = "Se lo tiene il tuo famiglio e nel gruppo non c'è un tank, resta Sicuro.",
	N1_3_0_PLATES_T = "Le targhe restano quelle dell'addon",
	N1_3_0_PLATES_L = "In combattimento non dovrebbero tornare quelle del gioco. Non ancora provato.",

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

} end)
