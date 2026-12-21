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

	-- 0.24.0
	N0_24_0_NEWS_T = "更新後に表示される内容",
	N0_24_0_NEWS_L = "更新後に一度だけ表示されます。",
	N0_24_0_NEWS_W = "更新後、何が変わったかをウィンドウでお知らせします。一度だけ開き、戦闘中やインスタンスでは開きません。",
	N0_24_0_NEWS_1 = "まとめを読み、行をクリックすると詳細が見られます。",
	N0_24_0_NEWS_2 = "「情報」ページの「更新内容」ボタンでまた開けます。",
	N0_24_0_NEWS_3 = "「機能」ページのスイッチでオフにできます。",
	N0_24_0_GROUPPLACE_T = "グループ距離：表示位置を選べます",
	N0_24_0_GROUPPLACE_L = "今はリソースバー内。下や右上も選べます。",
	N0_24_0_PLATESCALE_T = "ネームプレートの自由なサイズ",
	N0_24_0_PLATESCALE_L = "半分からダブルサイズまで、Plateswardenカードで調整できます。",
	N0_24_0_LEVELS_T = "敵のレベルをWoWのように色分け",
	N0_24_0_LEVELS_L = "グレー、緑、黄、オレンジ、赤、最上位はパープル。",

	-- 0.23.1
	N0_23_1_TICKS_T = "リアルタイム更新が再び動作",
	N0_23_1_TICKS_L = "Plateswarden、接近、記録がまた更新されます。",
	N0_23_1_PLATES_T = "Plateswarden：バッジとマーカー",
	N0_23_1_PLATES_L = "まるいバッジ、バーの上のディスク、レイドマーカーが戻りました。",
	N0_23_1_FONTS_T = "アドオン自前のフォント",
	N0_23_1_FONTS_L = "読み込まれるようになりました。ハングルと中文の名前が表示されるはずです。",
	N0_23_1_LASTFIGHT_T = "直前の戦闘が残ります",
	N0_23_1_LASTFIGHT_L = "次の戦闘が始まるまで、ウィンドウはそのデータを保持します。",

	-- 0.23.0
	N0_23_0_FEATURES_T = "機能ごとにスイッチ",
	N0_23_0_FEATURES_L = "使わないものはオフに。保存したものは失われません。",
	N0_23_0_FEATURES_W = "機能ごとに専用のスイッチがあります。オフの機能は何も描かず、時間も使いません。保存した内容は残ります。",
	N0_23_0_FEATURES_1 = "設定ウィンドウを開き、「機能」ページへ。",
	N0_23_0_FEATURES_2 = "スイッチで機能をオフにし、いつでもオンに戻せます。",
	N0_23_0_FEATURES_3 = "うすいスイッチは、使えない理由を示します。",
	N0_23_0_ANNOUNCE_T = "CC のお知らせ",
	N0_23_0_ANNOUNCE_L = "オプション：自分でオンにするまでオフです。",
	N0_23_0_ANNOUNCE_W = "CC にかかるたびに、パーティーまたはレイドのチャットへメッセージを1つ送ります（ゲームがアドオンに知らせる場合）。他の人が読めます。",
	N0_23_0_ANNOUNCE_1 = "「CC にかかったらパーティーに知らせる」にチェックを入れます。",
	N0_23_0_ANNOUNCE_2 = "チャンネルを選びます：「パーティーまたはレイド」、または「発言」（インスタンスのみ）。",
	N0_23_0_ANNOUNCE_3 = "詳細は、ゲームが読み取りを許す場合にだけ加わります。",
	N0_23_0_POOL_T = "お知らせ：足元のダメージ",
	N0_23_0_POOL_L = "自分でオンにするまでオフです。推測であり、検出ではありません。",
} end)
