-- Russian news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("ruRU", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Новости",
	NEWS_SUMMARY = "Сводка",
	NEWS_SKIPPED = "Пропущенные версии:",
	NEWS_OTHERS = "Другие версии:",
	NEWS_OPEN = "Открыть настройку",
	NEWS_TIP_CLOSE = "Закрыть",
	NEWS_TIP_BACK = "Назад",
	NEWS_TIP_NEXT = "Далее",
	NEWS_TIP_DONE = "Готово",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Можно ли прервать заклинание?",
	N1_1_0_CASTBAR_L = "На полосах здоровья это показывают цвет и значок.",
	N1_1_0_CASTBAR_W = "Полоса заклинания на полосах Plateswarden показывает это цветом и значком, если игра это сообщает. В игре ещё не проверено.",
	N1_1_0_CASTBAR_1 = "Синяя, ладонь: можно прервать.",
	N1_1_0_CASTBAR_2 = "Жёлтая, секундомер: можно, но твоя способность не готова.",
	N1_1_0_CASTBAR_3 = "Серая, замок: нельзя. Фиолетовая, вопросительный знак: неизвестно.",
	N1_1_0_COACHMAY_T = "Прервать? когда никто не знает",
	N1_1_0_COACHMAY_L = "Coach больше не говорит, что можно прервать, когда это неизвестно.",
	N1_1_0_TOOLTIPS_T = "Подсказки в цветах темы",
	N1_1_0_TOOLTIPS_L = "Все подсказки аддона, и у кнопки у миникарты тоже.",

	-- 1.0.0
	N1_0_0_V1_T = "Версия 1.0.0: все функции",
	N1_0_0_V1_L = "Каждая функция есть в аддоне. Некоторые ещё не проверены в игре.",
	N1_0_0_TIMETOPULL_T = "Время до срыва, в Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "Прогноз: когда моб может сменить цель, до 10 с.",
	N1_0_0_PREAGGRO_T = "Считать врагов до пула",
	N1_0_0_PREAGGRO_L = "Догадка, выключено, пока ты не включишь в Dungeon Focus.",
	N1_0_0_COACHFLEE_T = "Сигнал: может убежать",
	N1_0_0_COACHFLEE_L = "Пока молчит: ждёт проверки в игре.",

	-- 0.24.0
	N0_24_0_NEWS_T = "Новости после обновления",
	N0_24_0_NEWS_L = "Показываются один раз после обновления, в спокойный момент.",
	N0_24_0_NEWS_W = "После обновления окно расскажет, что изменилось. Оно открывается один раз и никогда не в бою или в инстансе.",
	N0_24_0_NEWS_1 = "Прочитай сводку и нажми на пункт, чтобы узнать больше.",
	N0_24_0_NEWS_2 = "Открой его снова кнопкой «Новости» на странице «Инфо».",
	N0_24_0_NEWS_3 = "Выключи его переключателем на странице «Функции».",
	N0_24_0_GROUPPLACE_T = "Дистанция группы: выберите место",
	N0_24_0_GROUPPLACE_L = "Теперь в полосе ресурса; или под рамкой, или вверху справа.",
	N0_24_0_PLATESCALE_T = "Свободный размер полос",
	N0_24_0_PLATESCALE_L = "От половины до двойного, на карточке Plateswarden.",
	N0_24_0_LEVELS_T = "Уровни врагов в цвете, как в WoW",
	N0_24_0_LEVELS_L = "Серый, зелёный, жёлтый, оранжевый, красный и сверху фиолетовый.",

} end)
