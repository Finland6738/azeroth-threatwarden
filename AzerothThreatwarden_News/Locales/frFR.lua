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

	-- 0.23.0
	N0_23_0_FEATURES_T = "Un interrupteur par fonction",
	N0_23_0_FEATURES_L = "Coupe ce que tu n'utilises pas : rien de ce que tu as enregistré n'est perdu.",
	N0_23_0_FEATURES_W = "Chaque fonction a son interrupteur. Une fonction coupée ne dessine rien et ne prend aucun temps. Ce que tu as enregistré reste.",
	N0_23_0_FEATURES_1 = "Ouvre la fenêtre des réglages, puis la page Fonctions.",
	N0_23_0_FEATURES_2 = "Coupe une fonction avec son interrupteur, et rallume-la quand tu veux.",
	N0_23_0_FEATURES_3 = "Un interrupteur grisé dit pourquoi on ne peut pas l'utiliser.",
	N0_23_0_ANNOUNCE_T = "Annonce des CC",
	N0_23_0_ANNOUNCE_L = "Facultatif : reste désactivé tant que tu ne l'actives pas.",
	N0_23_0_ANNOUNCE_W = "Un message de discussion à ton groupe ou raid pour chaque CC que tu subis, si le jeu en informe l'addon. Les autres le lisent.",
	N0_23_0_ANNOUNCE_1 = "Coche «Prévenir mon groupe quand je subis un CC».",
	N0_23_0_ANNOUNCE_2 = "Choisis le canal : «Groupe ou raid» ou «Dire» (en instance seulement).",
	N0_23_0_ANNOUNCE_3 = "D'autres détails s'ajoutent seulement là où le jeu permet de les lire.",
	N0_23_0_POOL_T = "Alerte : dégâts sous tes pieds",
	N0_23_0_POOL_L = "Désactivée tant que tu ne l'actives pas. Une supposition, pas une détection.",
} end)
