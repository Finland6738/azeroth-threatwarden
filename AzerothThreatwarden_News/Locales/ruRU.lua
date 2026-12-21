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

	-- 0.23.1
	N0_23_1_TICKS_T = "Обновления снова работают",
	N0_23_1_TICKS_L = "Plateswarden, близость и записи снова обновляются.",
	N0_23_1_PLATES_T = "Plateswarden: значок и метки",
	N0_23_1_PLATES_L = "Круглый значок, диск над полосами, рейдовые метки снова на месте.",
	N0_23_1_FONTS_T = "Шрифты аддона",
	N0_23_1_FONTS_L = "Теперь они загружаются: имена на корейском и китайском должны отображаться.",
	N0_23_1_LASTFIGHT_T = "Последний бой остаётся",
	N0_23_1_LASTFIGHT_L = "Окна хранят его данные до начала следующего боя.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "Переключатель для каждой функции",
	N0_23_0_FEATURES_L = "Выключай ненужное: ничего из сохранённого не пропадёт.",
	N0_23_0_FEATURES_W = "У каждой функции свой переключатель. Выключенная ничего не рисует и не тратит время. Сохранённое остаётся.",
	N0_23_0_FEATURES_1 = "Открой окно настроек, затем страницу «Функции».",
	N0_23_0_FEATURES_2 = "Выключи функцию её переключателем и включи снова, когда нужно.",
	N0_23_0_FEATURES_3 = "Затемнённый переключатель объясняет, почему им нельзя пользоваться.",
	N0_23_0_ANNOUNCE_T = "Объявление о CC",
	N0_23_0_ANNOUNCE_L = "Необязательно: выключено, пока ты не включишь.",
	N0_23_0_ANNOUNCE_W = "Одно сообщение в чат группы или рейда за каждый CC на тебе, если игра сообщает о нём аддону. Его читают другие.",
	N0_23_0_ANNOUNCE_1 = "Отметь «Сообщать группе, когда на меня действует CC».",
	N0_23_0_ANNOUNCE_2 = "Выбери канал: «Группа или рейд» или «Сказать» (только в инстансах).",
	N0_23_0_ANNOUNCE_3 = "Подробности добавляются, только если игра позволяет их прочитать.",
	N0_23_0_POOL_T = "Предупреждение: урон под ногами",
	N0_23_0_POOL_L = "Выключено, пока ты не включишь. Это догадка, а не обнаружение.",
} end)
