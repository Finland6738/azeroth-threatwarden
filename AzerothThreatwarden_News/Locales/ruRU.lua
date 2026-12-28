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

	-- 1.2.0
	N1_2_0_REPORTS_T = "У отчётов своё окно",
	N1_2_0_REPORTS_L = "Монитор остаётся открытым рядом. Каждый бой — строка.",
	N1_2_0_REPORTS_W = "Записанные бои собраны в таблице, в окне рядом с Монитором. Новое окно ещё не проверено в игре.",
	N1_2_0_REPORTS_1 = "Четыре значка в строке: открыть, повтор, экспорт, удалить.",
	N1_2_0_REPORTS_2 = "Нажми на название столбца, чтобы сортировать по нему.",
	N1_2_0_REPORTS_3 = "Удалить все… убирает все записи после одного вопроса.",
	N1_2_0_ESC_T = "Esc закрывает по одному окну",
	N1_2_0_ESC_L = "Сначала последнее открытое, а не все сразу.",
	N1_2_0_PLACES_T = "Аналитика по местам",
	N1_2_0_PLACES_L = "Если игра скрывает имена врагов, бои сгруппированы по местам.",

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

} end)
