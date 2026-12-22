-- Spanish news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("esES", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Novedades",
	NEWS_SUMMARY = "Resumen",
	NEWS_SKIPPED = "Versiones omitidas:",
	NEWS_OTHERS = "Otras versiones:",
	NEWS_OPEN = "Abrir el ajuste",
	NEWS_TIP_CLOSE = "Cerrar",
	NEWS_TIP_BACK = "Atrás",
	NEWS_TIP_NEXT = "Siguiente",
	NEWS_TIP_DONE = "Listo",

	-- 1.0.0
	N1_0_0_V1_T = "Versión 1.0.0: todas las funciones",
	N1_0_0_V1_L = "Cada función está en el addon. Algunas aún no se han probado en el juego.",
	N1_0_0_TIMETOPULL_T = "Tiempo para el pull, en Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "Una predicción: cuándo un mob puede cambiar de manos, hasta 10 s.",
	N1_0_0_PREAGGRO_T = "Contar enemigos antes de un pull",
	N1_0_0_PREAGGRO_L = "Una suposición, apagada hasta que la actives en Dungeon Focus.",
	N1_0_0_COACHFLEE_T = "Señal: puede huir",
	N1_0_0_COACHFLEE_L = "Callada por ahora: espera una prueba en el juego.",

	-- 0.24.0
	N0_24_0_NEWS_T = "Novedades tras una actualización",
	N0_24_0_NEWS_L = "Se muestra una vez tras actualizar, en un momento tranquilo.",
	N0_24_0_NEWS_W = "Tras una actualización, una ventana te cuenta qué ha cambiado. Se abre una vez, nunca en combate ni en una instancia.",
	N0_24_0_NEWS_1 = "Lee el resumen y haz clic en un punto para ver más.",
	N0_24_0_NEWS_2 = "Ábrela de nuevo con el botón Novedades de la página Info.",
	N0_24_0_NEWS_3 = "Desactívala con su interruptor en la página Funciones.",
	N0_24_0_GROUPPLACE_T = "Distancia del grupo: elige el sitio",
	N0_24_0_GROUPPLACE_L = "Ahora en la barra de recursos; o debajo, o arriba a la derecha.",
	N0_24_0_PLATESCALE_T = "Tamaño libre de las placas",
	N0_24_0_PLATESCALE_L = "De la mitad al doble, en la tarjeta Plateswarden.",
	N0_24_0_LEVELS_T = "Niveles de enemigos en color, como en WoW",
	N0_24_0_LEVELS_L = "Gris, verde, amarillo, naranja, rojo y morado arriba.",

	-- 0.23.1
	N0_23_1_TICKS_T = "Las actualizaciones vuelven a funcionar",
	N0_23_1_TICKS_L = "Plateswarden, la proximidad y las grabaciones se actualizan de nuevo.",
	N0_23_1_PLATES_T = "Plateswarden: insignia y marcas",
	N0_23_1_PLATES_L = "Insignia redonda, disco sobre las barras y marcas de banda de vuelta.",
	N0_23_1_FONTS_T = "Las fuentes del addon",
	N0_23_1_FONTS_L = "Ya se cargan: los nombres en coreano y chino deberían verse.",
	N0_23_1_LASTFIGHT_T = "El último combate se queda",
	N0_23_1_LASTFIGHT_L = "Las ventanas conservan sus datos hasta que empiece el siguiente.",

} end)
