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

	-- 1.2.0
	N1_2_0_REPORTS_T = "报告有了自己的窗口",
	N1_2_0_REPORTS_L = "监视窗口在旁边保持打开，每场战斗一行。",
	N1_2_0_REPORTS_W = "录制的战斗显示在表格中，位于监视旁边的窗口里。新窗口尚未在游戏中测试。",
	N1_2_0_REPORTS_1 = "每行四个图标：打开、回放、导出、删除。",
	N1_2_0_REPORTS_2 = "点击列名即可排序。",
	N1_2_0_REPORTS_3 = "“全部删除…”会在询问一次后删除所有录制。",
	N1_2_0_ESC_T = "Esc 每次关闭一个窗口",
	N1_2_0_ESC_L = "先关闭最后打开的，不再一次全部关闭。",
	N1_2_0_PLACES_T = "按地点分析",
	N1_2_0_PLACES_L = "当游戏隐藏敌人名字时，战斗按地点分组。",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "这个施法能打断吗？",
	N1_1_0_CASTBAR_L = "姓名板上用颜色和符号告诉你。",
	N1_1_0_CASTBAR_W = "Plateswarden 姓名板的施法条用颜色和符号告诉你，前提是游戏提供这一信息。尚未在游戏中测试。",
	N1_1_0_CASTBAR_1 = "蓝色，手掌：可以打断。",
	N1_1_0_CASTBAR_2 = "黄色，秒表：可以打断，但你的技能尚未就绪。",
	N1_1_0_CASTBAR_3 = "灰色，锁：无法打断。紫色，问号：无法得知。",
	N1_1_0_COACHMAY_T = "无法得知时显示“打断？”",
	N1_1_0_COACHMAY_L = "无法得知时，Coach 不再说你可以打断。",
	N1_1_0_TOOLTIPS_T = "提示使用主题的颜色",
	N1_1_0_TOOLTIPS_L = "插件的所有提示，包括小地图按钮的提示。",

	-- 1.0.0
	N1_0_0_V1_T = "1.0.0 版：全部功能",
	N1_0_0_V1_L = "每个功能都已加入插件，部分尚未在游戏中测试。",
	N1_0_0_TIMETOPULL_T = "拉怪倒计时，在 Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "预测：怪物何时可能易手，最多 10 秒。",
	N1_0_0_PREAGGRO_T = "拉怪前统计敌人",
	N1_0_0_PREAGGRO_L = "猜测，在 Dungeon Focus 中打开前一直关闭。",
	N1_0_0_COACHFLEE_T = "信号：可能逃跑",
	N1_0_0_COACHFLEE_L = "暂时不显示：等待游戏内检查。",

} end)
