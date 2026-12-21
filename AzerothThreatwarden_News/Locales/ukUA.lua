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

	-- 0.23.1
	N0_23_1_TICKS_T = "Оновлення знову працюють",
	N0_23_1_TICKS_L = "Plateswarden, близькість і записи знову оновлюються.",
	N0_23_1_PLATES_T = "Plateswarden: значок і мітки",
	N0_23_1_PLATES_L = "Круглий значок, диск над смугами, рейдові мітки знову на місці.",
	N0_23_1_FONTS_T = "Шрифти аддона",
	N0_23_1_FONTS_L = "Тепер вони завантажуються: імена корейською та китайською мають з'являтися.",
	N0_23_1_LASTFIGHT_T = "Останній бій лишається",
	N0_23_1_LASTFIGHT_L = "Вікна зберігають його дані до початку наступного бою.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "Перемикач для кожної функції",
	N0_23_0_FEATURES_L = "Вимикай непотрібне: нічого збереженого не втратиться.",
	N0_23_0_FEATURES_W = "Кожна функція має свій перемикач. Вимкнена нічого не малює й не витрачає часу. Збережене лишається.",
	N0_23_0_FEATURES_1 = "Відкрий вікно налаштувань, потім сторінку «Функції».",
	N0_23_0_FEATURES_2 = "Вимкни функцію її перемикачем і ввімкни знову, коли захочеш.",
	N0_23_0_FEATURES_3 = "Затемнений перемикач пояснює, чому ним не можна користуватися.",
	N0_23_0_ANNOUNCE_T = "Оголошення про CC",
	N0_23_0_ANNOUNCE_L = "Необов'язково: вимкнено, доки ти не ввімкнеш.",
	N0_23_0_ANNOUNCE_W = "Одне повідомлення в чат групи чи рейду за кожен CC на тобі, якщо гра повідомляє про нього аддон. Його читають інші.",
	N0_23_0_ANNOUNCE_1 = "Познач «Повідомляти групу, коли на мене діє CC».",
	N0_23_0_ANNOUNCE_2 = "Обери канал: «Група або рейд» або «Сказати» (лише в інстансах).",
	N0_23_0_ANNOUNCE_3 = "Подробиці додаються, лише якщо гра дозволяє їх прочитати.",
	N0_23_0_POOL_T = "Попередження: шкода під ногами",
	N0_23_0_POOL_L = "Вимкнено, доки ти не ввімкнеш. Це здогад, а не виявлення.",
} end)
