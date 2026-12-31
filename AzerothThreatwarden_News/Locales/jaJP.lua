-- Japanese news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("jaJP", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "更新内容",
	NEWS_SUMMARY = "まとめ",
	NEWS_SKIPPED = "スキップしたバージョン：",
	NEWS_OTHERS = "他のバージョン：",
	NEWS_OPEN = "設定を開く",
	NEWS_TIP_CLOSE = "閉じる",
	NEWS_TIP_BACK = "戻る",
	NEWS_TIP_NEXT = "次へ",
	NEWS_TIP_DONE = "完了",

	-- 1.3.0
	N1_3_0_LEGEND_T = "ゲーム内のガイド",
	N1_3_0_LEGEND_L = "色、アイコン、マークの意味がすべて分かります。",
	N1_3_0_LEGEND_W = "設定のページで、オンにした機能の表示を見ながら確認できます。ゲーム内ではまだ試していません。",
	N1_3_0_LEGEND_1 = "設定を開き、ガイドのページを選びます。",
	N1_3_0_LEGEND_2 = "またはチャットに /atw legend と入力。",
	N1_3_0_WARD_T = "ガード：タンクの状態",
	N1_3_0_WARD_L = "タンクでないのに敵を保持すると「危険」です。",
	N1_3_0_WARD_W = "余裕を持って敵を保持するタンクは「安全」ではなく「ガード」になります。マグネットと専用の色つき。ゲーム内ではまだ試していません。",
	N1_3_0_WARD_1 = "タンクに指定しないと「危険」になります。",
	N1_3_0_WARD_2 = "ソロで敵を保持すると、タンクでも危険です。",
	N1_3_0_WARD_3 = "タンク不在でペットが保持中なら「安全」です。",
	N1_3_0_PLATES_T = "ネームプレートはアドオンのまま",
	N1_3_0_PLATES_L = "戦闘中にゲーム側へ戻らないはずです。未確認。",

	-- 1.2.0
	N1_2_0_REPORTS_T = "レポートが専用ウィンドウに",
	N1_2_0_REPORTS_L = "モニターは横に開いたまま。戦闘ごとに一行です。",
	N1_2_0_REPORTS_W = "記録した戦闘は、モニターの横のウィンドウの表に出ます。新しいウィンドウはゲーム内ではまだ試していません。",
	N1_2_0_REPORTS_1 = "各行に4つのアイコン：開く、リプレイ、出力、削除。",
	N1_2_0_REPORTS_2 = "見出しをクリックすると並び順が変わります。",
	N1_2_0_REPORTS_3 = "「すべて削除…」は一度確認してから全記録を消します。",
	N1_2_0_ESC_T = "Esc はウィンドウを一つずつ閉じます",
	N1_2_0_ESC_L = "最後に開いたものから。一度に全部は閉じません。",
	N1_2_0_PLACES_T = "エリア別の分析",
	N1_2_0_PLACES_L = "ゲームが敵の名前を隠すとき、戦闘をエリア別にまとめます。",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "この詠唱は妨害できる？",
	N1_1_0_CASTBAR_L = "ネームプレートの色とマークで分かります。",
	N1_1_0_CASTBAR_W = "Plateswarden のネームプレートの詠唱バーが、色とマークで示します。ゲームが情報を出す場合だけです。ゲーム内ではまだ試していません。",
	N1_1_0_CASTBAR_1 = "青、手：妨害できます。",
	N1_1_0_CASTBAR_2 = "黄、ストップウォッチ：妨害できますが、自分の技はまだ使えません。",
	N1_1_0_CASTBAR_3 = "グレー、ロック：妨害できません。パープル、はてなマーク：分かりません。",
	N1_1_0_COACHMAY_T = "分からないときは「妨害？」",
	N1_1_0_COACHMAY_L = "分からないとき、Coach は妨害できると言わなくなりました。",
	N1_1_0_TOOLTIPS_T = "テーマの色のツールチップ",
	N1_1_0_TOOLTIPS_L = "アドオンのすべてのツールチップ。ミニマップボタンのものも含みます。",

} end)
