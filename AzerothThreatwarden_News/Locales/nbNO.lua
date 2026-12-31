-- Norwegian news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("nbNO", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Nytt",
	NEWS_SUMMARY = "Oversikt",
	NEWS_SKIPPED = "Hoppet over versjoner:",
	NEWS_OTHERS = "Andre versjoner:",
	NEWS_OPEN = "Åpne innstillingen",
	NEWS_TIP_CLOSE = "Lukk",
	NEWS_TIP_BACK = "Tilbake",
	NEWS_TIP_NEXT = "Neste",
	NEWS_TIP_DONE = "Ferdig",

	-- 1.3.0
	N1_3_0_LEGEND_T = "En forklaring i spillet",
	N1_3_0_LEGEND_L = "Hva hver farge, hvert ikon og tegn betyr.",
	N1_3_0_LEGEND_W = "En side i Innstillinger viser hver med et bilde, bare for det du har slått på. Ikke prøvd i spillet ennå.",
	N1_3_0_LEGEND_1 = "Åpne Innstillinger og deretter siden Forklaring.",
	N1_3_0_LEGEND_2 = "Eller skriv /atw legend i chatten.",
	N1_3_0_WARD_T = "Vakt, tankens tilstand",
	N1_3_0_WARD_L = "Å holde en fiende uten å være tank er nå Fare.",
	N1_3_0_WARD_W = "En tank som holder en fiende med spillerom, ser Vakt i stedet for Trygg, med en magnet og egen farge. Ikke prøvd i spillet ennå.",
	N1_3_0_WARD_1 = "Velg tankrollen, ellers er det Fare å holde en fiende.",
	N1_3_0_WARD_2 = "Alene er det Fare å holde en fiende, tank eller ikke.",
	N1_3_0_WARD_3 = "Holder kjæledyret ditt den og gruppen mangler tank, er det Trygg.",
	N1_3_0_PLATES_T = "Tilleggets navneplater blir",
	N1_3_0_PLATES_L = "Spillets bør ikke komme tilbake i kamp. Ikke prøvd ennå.",

	-- 1.2.0
	N1_2_0_REPORTS_T = "Rapporter har sitt eget vindu",
	N1_2_0_REPORTS_L = "Monitor blir stående åpen ved siden av. Hver kamp er en rad.",
	N1_2_0_REPORTS_W = "Kampene du har tatt opp er i en tabell, i et vindu ved siden av Monitor. Det nye vinduet er ikke prøvd i spillet ennå.",
	N1_2_0_REPORTS_1 = "Fire ikoner per rad: åpne, reprise, eksport, slett.",
	N1_2_0_REPORTS_2 = "Klikk på navnet på en kolonne for å sortere.",
	N1_2_0_REPORTS_3 = "Slett alle… fjerner hvert opptak, etter ett spørsmål.",
	N1_2_0_ESC_T = "Esc lukker ett vindu om gangen",
	N1_2_0_ESC_L = "Det sist åpnede først, ikke lenger alle på én gang.",
	N1_2_0_PLACES_T = "Analyse etter sted",
	N1_2_0_PLACES_L = "Når spillet skjuler fiendenes navn, grupperes kamper etter sted.",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Kan casten avbrytes?",
	N1_1_0_CASTBAR_L = "På navneplatene viser en farge og et symbol det.",
	N1_1_0_CASTBAR_W = "Castlinjen på navneplatene til Plateswarden viser det med en farge og et symbol, hvis spillet avslører det. Ikke prøvd i spillet ennå.",
	N1_1_0_CASTBAR_1 = "Blå, en hånd: den kan avbrytes.",
	N1_1_0_CASTBAR_2 = "Gul, en stoppeklokke: den kan det, men evnen din er ikke klar.",
	N1_1_0_CASTBAR_3 = "Grå, en lås: den kan ikke. Lilla, et spørsmålstegn: ikke kjent.",
	N1_1_0_COACHMAY_T = "Avbryt? når ingen vet det",
	N1_1_0_COACHMAY_L = "Coach sier ikke lenger at du kan avbryte når det ikke er kjent.",
	N1_1_0_TOOLTIPS_T = "Verktøytips i temaets farger",
	N1_1_0_TOOLTIPS_L = "Alle tilleggets verktøytips, også minikartknappens.",

} end)
