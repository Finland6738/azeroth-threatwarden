-- Chinese (Simplified) news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("zhCN", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "更新内容",
	NEWS_SUMMARY = "概览",
	NEWS_SKIPPED = "已跳过的版本：",
	NEWS_OTHERS = "其他版本：",
	NEWS_OPEN = "打开设置",
	NEWS_TIP_CLOSE = "关闭",
	NEWS_TIP_BACK = "返回",
	NEWS_TIP_NEXT = "下一页",
	NEWS_TIP_DONE = "完成",

	-- 0.24.0
	N0_24_0_NEWS_T = "更新后的新内容",
	N0_24_0_NEWS_L = "更新后显示一次，在安静的时刻。",
	N0_24_0_NEWS_W = "更新后，会有一个窗口告诉你改了什么。它只打开一次，不会在战斗中或副本里出现。",
	N0_24_0_NEWS_1 = "阅读概览，点击某一项查看详情。",
	N0_24_0_NEWS_2 = "之后可用「信息」页的「更新内容」按钮再次打开。",
	N0_24_0_NEWS_3 = "可在「功能」页用它的开关关闭。",
	N0_24_0_GROUPPLACE_T = "队伍距离：可选显示位置",
	N0_24_0_GROUPPLACE_L = "现在显示在资源条内，也可放在框体下方或右上角。",
	N0_24_0_PLATESCALE_T = "姓名板大小自由调节",
	N0_24_0_PLATESCALE_L = "从一半到两倍，在 Plateswarden 卡片中设置。",
	N0_24_0_LEVELS_T = "敌人等级按难度着色，如同魔兽世界",
	N0_24_0_LEVELS_L = "灰、绿、黄、橙、红，最高为紫色。",

	-- 0.23.1
	N0_23_1_TICKS_T = "实时更新恢复正常",
	N0_23_1_TICKS_L = "Plateswarden、接近提示和记录会再次更新。",
	N0_23_1_PLATES_T = "Plateswarden：徽章与标记",
	N0_23_1_PLATES_L = "圆形徽章、条上方的圆盘，以及团队标记已恢复。",
	N0_23_1_FONTS_T = "插件自带字体",
	N0_23_1_FONTS_L = "现在可以加载：韩文和中文名字应能显示。",
	N0_23_1_LASTFIGHT_T = "上一场战斗会保留",
	N0_23_1_LASTFIGHT_L = "窗口会保留其数据，直到下一场战斗开始。",

	-- 0.23.0
	N0_23_0_FEATURES_T = "每个功能一个开关",
	N0_23_0_FEATURES_L = "关掉不用的功能：已保存的内容不会丢失。",
	N0_23_0_FEATURES_W = "每个功能都有自己的开关。关闭的功能不绘制任何内容，也不占用时间。你保存的内容会保留。",
	N0_23_0_FEATURES_1 = "打开设置窗口，再打开「功能」页。",
	N0_23_0_FEATURES_2 = "用开关关闭某个功能，随时可再打开。",
	N0_23_0_FEATURES_3 = "变暗的开关会说明为何无法使用。",
	N0_23_0_ANNOUNCE_T = "控制通报",
	N0_23_0_ANNOUNCE_L = "可选：在你打开之前一直关闭。",
	N0_23_0_ANNOUNCE_W = "每次你受到控制，就向队伍或团队发一条聊天消息（前提是游戏告知插件）。其他人可以看到。",
	N0_23_0_ANNOUNCE_1 = "勾选「被控制时告诉我的队伍」。",
	N0_23_0_ANNOUNCE_2 = "选择频道：「小队或团队」，或「说」（仅限副本）。",
	N0_23_0_ANNOUNCE_3 = "只有游戏允许读取时，才会加入更多细节。",
	N0_23_0_POOL_T = "提醒：脚下的伤害",
	N0_23_0_POOL_L = "在你打开之前一直关闭。这是猜测，不是检测。",
} end)
