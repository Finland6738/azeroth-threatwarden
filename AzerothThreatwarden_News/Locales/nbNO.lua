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

	-- 0.24.0
	N0_24_0_NEWS_T = "Nytt etter en oppdatering",
	N0_24_0_NEWS_L = "Vises én gang etter oppdateringen, i et rolig øyeblikk.",
	N0_24_0_NEWS_W = "Etter en oppdatering forteller et vindu hva som er endret. Det åpnes én gang, aldri i kamp eller i en instans.",
	N0_24_0_NEWS_1 = "Les oversikten og klikk på et punkt for å se mer.",
	N0_24_0_NEWS_2 = "Åpne det igjen med knappen Nytt på siden Info.",
	N0_24_0_NEWS_3 = "Slå det av med bryteren på siden Funksjoner.",
	N0_24_0_GROUPPLACE_T = "Gruppeavstand: velg plassering",
	N0_24_0_GROUPPLACE_L = "Nå i ressursstolpen, eller under rammen eller øverst til høyre.",
	N0_24_0_PLATESCALE_T = "Fri størrelse på navneplater",
	N0_24_0_PLATESCALE_L = "Fra det halve til det doble, på kortet Plateswarden.",
	N0_24_0_LEVELS_T = "Fiendenes nivå i farger som i WoW",
	N0_24_0_LEVELS_L = "Grå, grønn, gul, oransje, rød og øverst lilla.",

	-- 0.23.1
	N0_23_1_TICKS_T = "Direkteoppdateringene virker igjen",
	N0_23_1_TICKS_L = "Plateswarden, nærhet og opptak oppdateres igjen.",
	N0_23_1_PLATES_T = "Plateswarden: merke og markører",
	N0_23_1_PLATES_L = "Rundt merke, skive over stolpene og raidmarkører er tilbake.",
	N0_23_1_FONTS_T = "Utvidelsens egne skrifttyper",
	N0_23_1_FONTS_L = "De lastes nå: navn på koreansk og kinesisk skal kunne sees.",
	N0_23_1_LASTFIGHT_T = "Den siste kampen blir",
	N0_23_1_LASTFIGHT_L = "Vinduene beholder dataene til neste kamp begynner.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "Én bryter for hver funksjon",
	N0_23_0_FEATURES_L = "Slå av det du ikke bruker: ingenting lagret går tapt.",
	N0_23_0_FEATURES_W = "Hver funksjon har sin egen bryter. En avslått tegner ingenting og bruker ingen tid. Det du har lagret, blir.",
	N0_23_0_FEATURES_1 = "Åpne innstillingsvinduet og deretter siden Funksjoner.",
	N0_23_0_FEATURES_2 = "Slå av en funksjon med bryteren, og på igjen når som helst.",
	N0_23_0_FEATURES_3 = "En nedtonet bryter sier hvorfor den ikke kan brukes.",
	N0_23_0_ANNOUNCE_T = "CC-melding",
	N0_23_0_ANNOUNCE_L = "Valgfritt: forblir av til du slår det på.",
	N0_23_0_ANNOUNCE_W = "Én chatmelding til gruppen eller raiden din for hver CC du rammes av, hvis spillet sier fra til utvidelsen. Andre kan lese den.",
	N0_23_0_ANNOUNCE_1 = "Kryss av for \"Si fra til gruppen når jeg rammes av CC\".",
	N0_23_0_ANNOUNCE_2 = "Velg kanal: \"Gruppe eller raid\" eller \"Si\" (bare i instanser).",
	N0_23_0_ANNOUNCE_3 = "Flere detaljer legges til bare der spillet lar utvidelsen lese dem.",
	N0_23_0_POOL_T = "Varsel: skade under føttene",
	N0_23_0_POOL_L = "Av til du slår den på. En gjetning, ikke en oppdagelse.",
} end)
