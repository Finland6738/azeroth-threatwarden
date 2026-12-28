-- Chinese (Traditional) news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("zhTW", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "更新內容",
	NEWS_SUMMARY = "概覽",
	NEWS_SKIPPED = "已略過的版本：",
	NEWS_OTHERS = "其他版本：",
	NEWS_OPEN = "開啟設定",
	NEWS_TIP_CLOSE = "關閉",
	NEWS_TIP_BACK = "返回",
	NEWS_TIP_NEXT = "下一頁",
	NEWS_TIP_DONE = "完成",

	-- 1.2.0
	N1_2_0_REPORTS_T = "報告有了自己的視窗",
	N1_2_0_REPORTS_L = "監控視窗在旁邊保持開啟，每場戰鬥一行。",
	N1_2_0_REPORTS_W = "錄製的戰鬥顯示在表格中，位於監控旁邊的視窗裡。新視窗尚未在遊戲中測試。",
	N1_2_0_REPORTS_1 = "每行四個圖示：開啟、重播、匯出、刪除。",
	N1_2_0_REPORTS_2 = "點擊欄位名稱即可排序。",
	N1_2_0_REPORTS_3 = "「全部刪除…」會在詢問一次後刪除所有錄製。",
	N1_2_0_ESC_T = "Esc 每次關閉一個視窗",
	N1_2_0_ESC_L = "先關閉最後開啟的，不再一次全部關閉。",
	N1_2_0_PLACES_T = "按地點分析",
	N1_2_0_PLACES_L = "當遊戲隱藏敵人名字時，戰鬥按地點分組。",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "這個施法能打斷嗎？",
	N1_1_0_CASTBAR_L = "名條上用顏色和符號告訴你。",
	N1_1_0_CASTBAR_W = "Plateswarden 名條的施法條用顏色和符號告訴你，前提是遊戲提供這項資訊。尚未在遊戲中測試。",
	N1_1_0_CASTBAR_1 = "藍色，手掌：可以打斷。",
	N1_1_0_CASTBAR_2 = "黃色，碼錶：可以打斷，但你的技能尚未就緒。",
	N1_1_0_CASTBAR_3 = "灰色，鎖：無法打斷。紫色，問號：無法得知。",
	N1_1_0_COACHMAY_T = "無法得知時顯示「打斷？」",
	N1_1_0_COACHMAY_L = "無法得知時，Coach 不再說你可以打斷。",
	N1_1_0_TOOLTIPS_T = "提示使用主題的顏色",
	N1_1_0_TOOLTIPS_L = "插件的所有提示，包括小地圖按鈕的提示。",

	-- 1.0.0
	N1_0_0_V1_T = "1.0.0 版：全部功能",
	N1_0_0_V1_L = "每個功能都已加入插件，部分尚未在遊戲中測試。",
	N1_0_0_TIMETOPULL_T = "拉怪倒數，在 Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "預測：怪物何時可能易手，最多 10 秒。",
	N1_0_0_PREAGGRO_T = "拉怪前計算敵人",
	N1_0_0_PREAGGRO_L = "推測，在 Dungeon Focus 中開啟前一直關閉。",
	N1_0_0_COACHFLEE_T = "訊號：可能逃跑",
	N1_0_0_COACHFLEE_L = "暫時不顯示：等待遊戲內檢查。",

} end)
