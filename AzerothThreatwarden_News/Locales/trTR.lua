-- Turkish news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("trTR", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Yenilikler",
	NEWS_SUMMARY = "Özet",
	NEWS_SKIPPED = "Atlanan sürümler:",
	NEWS_OTHERS = "Diğer sürümler:",
	NEWS_OPEN = "Ayarı aç",
	NEWS_TIP_CLOSE = "Kapat",
	NEWS_TIP_BACK = "Geri",
	NEWS_TIP_NEXT = "İleri",
	NEWS_TIP_DONE = "Bitti",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Büyü kesilebilir mi?",
	N1_1_0_CASTBAR_L = "İsim çubuklarında bir renk ve bir simge söyler.",
	N1_1_0_CASTBAR_W = "Plateswarden isim çubuklarındaki büyü çubuğu, oyun bildirirse bunu renk ve simgeyle söyler. Oyunda henüz denenmedi.",
	N1_1_0_CASTBAR_1 = "Mavi, bir el: kesilebilir.",
	N1_1_0_CASTBAR_2 = "Sarı, bir kronometre: kesilebilir, ama yeteneğin hazır değil.",
	N1_1_0_CASTBAR_3 = "Gri, bir kilit: kesilemez. Mor, bir soru işareti: bilinmiyor.",
	N1_1_0_COACHMAY_T = "Kimse bilmediğinde: Kesilir mi?",
	N1_1_0_COACHMAY_L = "Coach, bilinmediğinde artık kesebileceğini söylemiyor.",
	N1_1_0_TOOLTIPS_T = "Temanın renklerinde ipuçları",
	N1_1_0_TOOLTIPS_L = "Eklentinin tüm ipuçları, mini harita düğmesininki de.",

	-- 1.0.0
	N1_0_0_V1_T = "Sürüm 1.0.0: tüm işlevler",
	N1_0_0_V1_L = "Her işlev eklentide. Bazıları oyunda henüz denenmedi.",
	N1_0_0_TIMETOPULL_T = "Devralma süresi, Dungeon Focus'ta",
	N1_0_0_TIMETOPULL_L = "Bir öngörü: bir mob ne zaman el değiştirebilir, 10 sn'ye kadar.",
	N1_0_0_PREAGGRO_T = "Pull öncesi düşmanları say",
	N1_0_0_PREAGGRO_L = "Bir tahmin, Dungeon Focus'ta sen açana kadar kapalı.",
	N1_0_0_COACHFLEE_T = "Sinyal: kaçabilir",
	N1_0_0_COACHFLEE_L = "Şimdilik sessiz: oyunda bir kontrol bekliyor.",

} end)
