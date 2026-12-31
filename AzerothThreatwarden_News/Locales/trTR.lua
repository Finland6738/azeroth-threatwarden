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

	-- 1.3.0
	N1_3_0_LEGEND_T = "Oyun içinde açıklamalar",
	N1_3_0_LEGEND_L = "Her renk, simge ve işaretin anlamı.",
	N1_3_0_LEGEND_W = "Ayarlar'daki bir sayfa her birini resimle gösterir, yalnızca açtığın özellikler için. Oyunda henüz denenmedi.",
	N1_3_0_LEGEND_1 = "Ayarlar'ı aç, sonra Açıklamalar sayfasını seç.",
	N1_3_0_LEGEND_2 = "Ya da sohbete /atw legend yaz.",
	N1_3_0_WARD_T = "Nöbet, tankın durumu",
	N1_3_0_WARD_L = "Tank değilken düşmanı tutmak artık Tehlike.",
	N1_3_0_WARD_W = "Düşmanı payla tutan tank, Güvenli yerine Nöbet görür; bir mıknatıs ve kendi rengiyle. Oyunda henüz denenmedi.",
	N1_3_0_WARD_1 = "Tank rolünü seç, yoksa düşmanı tutmak Tehlike sayılır.",
	N1_3_0_WARD_2 = "Tek başınayken düşmanı tutmak, tank olsan da Tehlike.",
	N1_3_0_WARD_3 = "Grupta tank yokken evcil hayvanın tutuyorsa Güvenli kalır.",
	N1_3_0_PLATES_T = "Eklentinin çubukları kalır",
	N1_3_0_PLATES_L = "Oyununkiler savaşta geri gelmemeli. Henüz denenmedi.",

	-- 1.2.0
	N1_2_0_REPORTS_T = "Raporların kendi penceresi var",
	N1_2_0_REPORTS_L = "Monitör yanında açık kalır. Her savaş bir satır.",
	N1_2_0_REPORTS_W = "Kaydedilen savaşlar, Monitörün yanındaki pencerede bir tabloda. Yeni pencere oyunda henüz denenmedi.",
	N1_2_0_REPORTS_1 = "Her satırda dört simge: aç, tekrar, dışa aktar, sil.",
	N1_2_0_REPORTS_2 = "Sıralamak için bir sütunun adına tıkla.",
	N1_2_0_REPORTS_3 = "Tümünü sil… bir sorudan sonra her kaydı siler.",
	N1_2_0_ESC_T = "Esc her seferinde bir pencere kapatır",
	N1_2_0_ESC_L = "Önce son açılan; artık hepsi birden değil.",
	N1_2_0_PLACES_T = "Yere göre Analiz",
	N1_2_0_PLACES_L = "Oyun düşman adlarını gizlerse savaşlar yere göre gruplanır.",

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

} end)
