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

	-- 0.23.0
	N0_23_0_FEATURES_T = "Un interruptor por función",
	N0_23_0_FEATURES_L = "Apaga lo que no uses: nada de lo que guardaste se pierde.",
	N0_23_0_FEATURES_W = "Cada función tiene su interruptor. Una apagada no dibuja nada ni gasta tiempo. Lo que guardaste se conserva.",
	N0_23_0_FEATURES_1 = "Abre la ventana de ajustes y luego la página Funciones.",
	N0_23_0_FEATURES_2 = "Apaga una función con su interruptor y enciéndela cuando quieras.",
	N0_23_0_FEATURES_3 = "Un interruptor atenuado dice por qué no se puede usar.",
	N0_23_0_ANNOUNCE_T = "Anuncio de CC",
	N0_23_0_ANNOUNCE_L = "Opcional: sigue apagado hasta que lo actives.",
	N0_23_0_ANNOUNCE_W = "Un mensaje de chat a tu grupo o banda por cada CC que sufras, si el juego se lo comunica al addon. Los demás lo leen.",
	N0_23_0_ANNOUNCE_1 = "Marca «Avisar a mi grupo cuando me afecte un CC».",
	N0_23_0_ANNOUNCE_2 = "Elige el canal: «Grupo o banda» o «Decir» (solo en instancias).",
	N0_23_0_ANNOUNCE_3 = "Se añaden más detalles solo donde el juego deja leerlos.",
	N0_23_0_POOL_T = "Aviso: daño bajo tus pies",
	N0_23_0_POOL_L = "Apagado hasta que lo actives. Una suposición, no una detección.",
} end)
