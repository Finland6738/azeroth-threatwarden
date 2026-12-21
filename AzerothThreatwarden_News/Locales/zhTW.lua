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

	-- 0.24.0
	N0_24_0_NEWS_T = "更新後的新內容",
	N0_24_0_NEWS_L = "更新後顯示一次，在安靜的時刻。",
	N0_24_0_NEWS_W = "更新後，會有一個視窗告訴你改了什麼。它只開啟一次，不會在戰鬥中或副本裡出現。",
	N0_24_0_NEWS_1 = "閱讀概覽，點擊某一項查看詳情。",
	N0_24_0_NEWS_2 = "之後可用「資訊」頁的「更新內容」按鈕再次開啟。",
	N0_24_0_NEWS_3 = "可在「功能」頁用它的開關關閉。",
	N0_24_0_GROUPPLACE_T = "隊伍距離：可選顯示位置",
	N0_24_0_GROUPPLACE_L = "現在顯示在資源條內，也可放在框架下方或右上角。",
	N0_24_0_PLATESCALE_T = "名條大小自由調整",
	N0_24_0_PLATESCALE_L = "從一半到兩倍，在 Plateswarden 卡片中設定。",
	N0_24_0_LEVELS_T = "敵人等級依難度著色，如同魔獸世界",
	N0_24_0_LEVELS_L = "灰、綠、黃、橙、紅，最高為紫色。",

	-- 0.23.1
	N0_23_1_TICKS_T = "即時更新恢復正常",
	N0_23_1_TICKS_L = "Plateswarden、接近提示和記錄會再次更新。",
	N0_23_1_PLATES_T = "Plateswarden：徽章與標記",
	N0_23_1_PLATES_L = "圓形徽章、條上方的圓盤，以及團隊標記已恢復。",
	N0_23_1_FONTS_T = "插件自帶字型",
	N0_23_1_FONTS_L = "現在可以載入：韓文和中文名字應能顯示。",
	N0_23_1_LASTFIGHT_T = "上一場戰鬥會保留",
	N0_23_1_LASTFIGHT_L = "視窗會保留其資料，直到下一場戰鬥開始。",

	-- 0.23.0
	N0_23_0_FEATURES_T = "每個功能一個開關",
	N0_23_0_FEATURES_L = "關掉不用的功能：已儲存的內容不會遺失。",
	N0_23_0_FEATURES_W = "每個功能都有自己的開關。關閉的功能不繪製任何內容，也不佔用時間。你儲存的內容會保留。",
	N0_23_0_FEATURES_1 = "開啟設定視窗，再開啟「功能」頁。",
	N0_23_0_FEATURES_2 = "用開關關閉某個功能，隨時可再開啟。",
	N0_23_0_FEATURES_3 = "變暗的開關會說明為何無法使用。",
	N0_23_0_ANNOUNCE_T = "控場通報",
	N0_23_0_ANNOUNCE_L = "選用：在你開啟之前一直關閉。",
	N0_23_0_ANNOUNCE_W = "每次你受到控場，就向隊伍或團隊發一則聊天訊息（前提是遊戲告知插件）。其他人看得到。",
	N0_23_0_ANNOUNCE_1 = "勾選「被控場時告訴我的隊伍」。",
	N0_23_0_ANNOUNCE_2 = "選擇頻道：「隊伍或團隊」，或「說」（僅限副本）。",
	N0_23_0_ANNOUNCE_3 = "只有遊戲允許讀取時，才會加入更多細節。",
	N0_23_0_POOL_T = "提醒：腳下的傷害",
	N0_23_0_POOL_L = "在你開啟之前一直關閉。這是推測，不是偵測。",
} end)
