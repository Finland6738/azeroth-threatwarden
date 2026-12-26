-- Ukrainian news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("ukUA", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Новини",
	NEWS_SUMMARY = "Підсумок",
	NEWS_SKIPPED = "Пропущені версії:",
	NEWS_OTHERS = "Інші версії:",
	NEWS_OPEN = "Відкрити налаштування",
	NEWS_TIP_CLOSE = "Закрити",
	NEWS_TIP_BACK = "Назад",
	NEWS_TIP_NEXT = "Далі",
	NEWS_TIP_DONE = "Готово",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Чи можна перервати заклинання?",
	N1_1_0_CASTBAR_L = "На смугах здоров’я це показують колір і значок.",
	N1_1_0_CASTBAR_W = "Смуга заклинання на смугах Plateswarden показує це кольором і значком, якщо гра це повідомляє. У грі ще не перевірено.",
	N1_1_0_CASTBAR_1 = "Синя, долоня: можна перервати.",
	N1_1_0_CASTBAR_2 = "Жовта, секундомір: можна, але твоя здібність не готова.",
	N1_1_0_CASTBAR_3 = "Сіра, замок: не можна. Фіолетова, знак питання: невідомо.",
	N1_1_0_COACHMAY_T = "Перервати? коли ніхто не знає",
	N1_1_0_COACHMAY_L = "Coach більше не каже, що можна перервати, коли це невідомо.",
	N1_1_0_TOOLTIPS_T = "Підказки в кольорах теми",
	N1_1_0_TOOLTIPS_L = "Усі підказки аддона, і в кнопки біля мінікарти теж.",

	-- 1.0.0
	N1_0_0_V1_T = "Версія 1.0.0: усі функції",
	N1_0_0_V1_L = "Кожна функція є в аддоні. Деякі ще не перевірені в грі.",
	N1_0_0_TIMETOPULL_T = "Час до зриву, у Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "Прогноз: коли моб може змінити ціль, до 10 с.",
	N1_0_0_PREAGGRO_T = "Рахувати ворогів до пулу",
	N1_0_0_PREAGGRO_L = "Здогад, вимкнено, доки ти не ввімкнеш у Dungeon Focus.",
	N1_0_0_COACHFLEE_T = "Сигнал: може втекти",
	N1_0_0_COACHFLEE_L = "Поки мовчить: чекає перевірки в грі.",

	-- 0.24.0
	N0_24_0_NEWS_T = "Новини після оновлення",
	N0_24_0_NEWS_L = "Показуються один раз після оновлення, у спокійну мить.",
	N0_24_0_NEWS_W = "Після оновлення вікно розповість, що змінилося. Воно відкривається один раз і ніколи в бою чи в інстансі.",
	N0_24_0_NEWS_1 = "Прочитай підсумок і натисни пункт, щоб дізнатися більше.",
	N0_24_0_NEWS_2 = "Відкрий його знову кнопкою «Новини» на сторінці «Інфо».",
	N0_24_0_NEWS_3 = "Вимкни його перемикачем на сторінці «Функції».",
	N0_24_0_GROUPPLACE_T = "Дистанція групи: оберіть місце",
	N0_24_0_GROUPPLACE_L = "Тепер у смузі ресурсу; або під рамкою, або вгорі праворуч.",
	N0_24_0_PLATESCALE_T = "Вільний розмір смуг",
	N0_24_0_PLATESCALE_L = "Від половини до подвійного, на картці Plateswarden.",
	N0_24_0_LEVELS_T = "Рівні ворогів у кольорі, як у WoW",
	N0_24_0_LEVELS_L = "Сірий, зелений, жовтий, помаранчевий, червоний і вгорі фіолетовий.",

} end)
