-- French news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("frFR", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Nouveautés",
	NEWS_SUMMARY = "Résumé",
	NEWS_SKIPPED = "Versions ignorées :",
	NEWS_OTHERS = "Autres versions :",
	NEWS_OPEN = "Ouvrir le réglage",
	NEWS_TIP_CLOSE = "Fermer",
	NEWS_TIP_BACK = "Retour",
	NEWS_TIP_NEXT = "Suivant",
	NEWS_TIP_DONE = "Terminé",

	-- 1.3.0
	N1_3_0_LEGEND_T = "Une légende dans le jeu",
	N1_3_0_LEGEND_L = "Ce que veut dire chaque couleur, icône et marque.",
	N1_3_0_LEGEND_W = "Une page des Réglages les montre avec une image, seulement pour ce que tu as activé. Pas encore essayé en jeu.",
	N1_3_0_LEGEND_1 = "Ouvre les Réglages, puis la page Légende.",
	N1_3_0_LEGEND_2 = "Ou écris /atw legend dans la discussion.",
	N1_3_0_WARD_T = "Garde, l'état du tank",
	N1_3_0_WARD_L = "Tenir un ennemi sans être tank affiche désormais Danger.",
	N1_3_0_WARD_W = "Un tank qui tient un ennemi avec de la marge lit Garde et non Sûr, avec un aimant et sa propre couleur. Pas encore essayé en jeu.",
	N1_3_0_WARD_1 = "Choisis le rôle de tank, sinon tenir un ennemi affiche Danger.",
	N1_3_0_WARD_2 = "En solo, tenir un ennemi est un Danger, tank ou non.",
	N1_3_0_WARD_3 = "Si ton familier le tient et que le groupe n'a pas de tank, c'est Sûr.",
	N1_3_0_PLATES_T = "Les barres de l'addon restent",
	N1_3_0_PLATES_L = "Celles du jeu ne devraient plus revenir en combat. Pas encore essayé.",

	-- 1.2.0
	N1_2_0_REPORTS_T = "Les rapports ont leur propre fenêtre",
	N1_2_0_REPORTS_L = "Le Moniteur reste ouvert à côté. Chaque combat est une ligne.",
	N1_2_0_REPORTS_W = "Tes combats enregistrés sont dans un tableau, dans une fenêtre à côté du Moniteur. La nouvelle fenêtre n'est pas encore testée en jeu.",
	N1_2_0_REPORTS_1 = "Quatre icônes par ligne : ouvrir, replay, exporter, supprimer.",
	N1_2_0_REPORTS_2 = "Clique sur le nom d'une colonne pour trier.",
	N1_2_0_REPORTS_3 = "Tout supprimer… efface chaque enregistrement, après une question.",
	N1_2_0_ESC_T = "Échap ferme une fenêtre à la fois",
	N1_2_0_ESC_L = "D'abord la dernière ouverte, plus toutes d'un coup.",
	N1_2_0_PLACES_T = "Analytics par lieu",
	N1_2_0_PLACES_L = "Si le jeu cache le nom des ennemis, les combats sont classés par lieu.",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Le sort peut-il être interrompu ?",
	N1_1_0_CASTBAR_L = "Sur les barres de nom, une couleur et un symbole le disent.",
	N1_1_0_CASTBAR_W = "La barre d'incantation des barres de nom de Plateswarden le dit avec une couleur et un symbole, si le jeu le révèle. Pas encore essayé en jeu.",
	N1_1_0_CASTBAR_1 = "Bleue, une main : il peut être interrompu.",
	N1_1_0_CASTBAR_2 = "Jaune, un chronomètre : il peut l'être, mais ta capacité n'est pas prête.",
	N1_1_0_CASTBAR_3 = "Grise, un cadenas : il ne peut pas l'être. Violette, un point d'interrogation : on ne sait pas.",
	N1_1_0_COACHMAY_T = "Interrompre ? quand personne ne sait",
	N1_1_0_COACHMAY_L = "Le Coach ne dit plus que tu peux le faire quand on ne le sait pas.",
	N1_1_0_TOOLTIPS_T = "Les infobulles aux couleurs du thème",
	N1_1_0_TOOLTIPS_L = "Toutes celles de l'addon, même celle du bouton de la minicarte.",

} end)
