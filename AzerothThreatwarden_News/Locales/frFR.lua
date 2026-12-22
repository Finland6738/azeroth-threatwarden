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

	-- 1.0.0
	N1_0_0_V1_T = "Version 1.0.0 : toutes les fonctions",
	N1_0_0_V1_L = "Chaque fonction est dans l'addon. Certaines ne sont pas encore testées en jeu.",
	N1_0_0_TIMETOPULL_T = "Temps avant le pull, dans Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "Une prédiction : quand un mob peut changer de porteur, jusqu'à 10 s.",
	N1_0_0_PREAGGRO_T = "Compter les ennemis avant un pull",
	N1_0_0_PREAGGRO_L = "Une supposition, désactivée tant que tu ne l'actives pas dans Dungeon Focus.",
	N1_0_0_COACHFLEE_T = "Signal : peut fuir",
	N1_0_0_COACHFLEE_L = "Silencieux pour l'instant : il attend une vérification en jeu.",

	-- 0.24.0
	N0_24_0_NEWS_T = "Nouveautés après une mise à jour",
	N0_24_0_NEWS_L = "Montrées une fois après la mise à jour, à un moment calme.",
	N0_24_0_NEWS_W = "Après une mise à jour, une fenêtre te dit ce qui a changé. Elle s'ouvre une fois, jamais en combat ni en instance.",
	N0_24_0_NEWS_1 = "Lis le résumé et clique sur un point pour en savoir plus.",
	N0_24_0_NEWS_2 = "Rouvre-la avec le bouton Nouveautés de la page Infos.",
	N0_24_0_NEWS_3 = "Désactive-la avec son interrupteur dans la page Fonctions.",
	N0_24_0_GROUPPLACE_T = "Distance du groupe : choisissez où",
	N0_24_0_GROUPPLACE_L = "Maintenant dans la barre de ressource, ou dessous, ou en haut à droite.",
	N0_24_0_PLATESCALE_T = "Taille libre des barres de nom",
	N0_24_0_PLATESCALE_L = "De la moitié au double, dans la carte Plateswarden.",
	N0_24_0_LEVELS_T = "Niveaux des ennemis en couleur, comme dans WoW",
	N0_24_0_LEVELS_L = "Gris, vert, jaune, orange, rouge et violet au sommet.",

	-- 0.23.1
	N0_23_1_TICKS_T = "Les mises à jour refonctionnent",
	N0_23_1_TICKS_L = "Plateswarden, la proximité et les enregistrements se mettent de nouveau à jour.",
	N0_23_1_PLATES_T = "Plateswarden : badge et marqueurs",
	N0_23_1_PLATES_L = "Badge rond, disque au-dessus des barres, marqueurs de raid de retour.",
	N0_23_1_FONTS_T = "Les polices de l'addon",
	N0_23_1_FONTS_L = "Elles se chargent enfin : les noms en coréen et en chinois devraient s'afficher.",
	N0_23_1_LASTFIGHT_T = "Le dernier combat reste",
	N0_23_1_LASTFIGHT_L = "Les fenêtres gardent ses données jusqu'au début du combat suivant.",

} end)
