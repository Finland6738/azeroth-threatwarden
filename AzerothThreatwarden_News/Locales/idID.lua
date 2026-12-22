-- Indonesian news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("idID", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Yang baru",
	NEWS_SUMMARY = "Ringkasan",
	NEWS_SKIPPED = "Versi terlewat:",
	NEWS_OTHERS = "Versi lain:",
	NEWS_OPEN = "Buka setelan",
	NEWS_TIP_CLOSE = "Tutup",
	NEWS_TIP_BACK = "Kembali",
	NEWS_TIP_NEXT = "Lanjut",
	NEWS_TIP_DONE = "Selesai",

	-- 1.0.0
	N1_0_0_V1_T = "Versi 1.0.0: semua fungsi",
	N1_0_0_V1_L = "Setiap fungsi ada di addon. Beberapa belum dicoba di dalam game.",
	N1_0_0_TIMETOPULL_T = "Waktu ke pull, di Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "Prediksi: kapan sebuah mob bisa berpindah tangan, hingga 10 dtk.",
	N1_0_0_PREAGGRO_T = "Hitung musuh sebelum pull",
	N1_0_0_PREAGGRO_L = "Tebakan, mati sampai kamu menyalakannya di Dungeon Focus.",
	N1_0_0_COACHFLEE_T = "Sinyal: mungkin kabur",
	N1_0_0_COACHFLEE_L = "Diam untuk sekarang: menunggu pemeriksaan di dalam game.",

	-- 0.24.0
	N0_24_0_NEWS_T = "Yang baru setelah pembaruan",
	N0_24_0_NEWS_L = "Muncul sekali setelah pembaruan, di saat yang tenang.",
	N0_24_0_NEWS_W = "Setelah pembaruan, sebuah jendela memberi tahu apa yang berubah. Jendela ini terbuka sekali, tidak pernah saat bertarung atau di instance.",
	N0_24_0_NEWS_1 = "Baca ringkasannya dan klik satu butir untuk melihat lebih lanjut.",
	N0_24_0_NEWS_2 = "Buka lagi dengan tombol Yang baru di halaman Info.",
	N0_24_0_NEWS_3 = "Matikan dengan sakelarnya di halaman Fitur.",
	N0_24_0_GROUPPLACE_T = "Jarak grup: pilih tempatnya",
	N0_24_0_GROUPPLACE_L = "Kini di bilah sumber daya; atau di bawah, atau kanan atas.",
	N0_24_0_PLATESCALE_T = "Ukuran bebas papan nama",
	N0_24_0_PLATESCALE_L = "Dari setengah hingga dua kali lipat, di kartu Plateswarden.",
	N0_24_0_LEVELS_T = "Level musuh berwarna seperti di WoW",
	N0_24_0_LEVELS_L = "Abu-abu, hijau, kuning, oranye, merah, dan ungu di puncak.",

	-- 0.23.1
	N0_23_1_TICKS_T = "Pembaruan langsung jalan lagi",
	N0_23_1_TICKS_L = "Plateswarden, kedekatan, dan rekaman diperbarui lagi.",
	N0_23_1_PLATES_T = "Plateswarden: lencana dan penanda",
	N0_23_1_PLATES_L = "Lencana bulat, cakram di atas bar, penanda raid kembali.",
	N0_23_1_FONTS_T = "Font bawaan addon",
	N0_23_1_FONTS_L = "Sekarang font termuat: nama dalam bahasa Korea dan Tionghoa seharusnya tampil.",
	N0_23_1_LASTFIGHT_T = "Pertarungan terakhir tetap ada",
	N0_23_1_LASTFIGHT_L = "Jendela menyimpan datanya sampai pertarungan berikutnya mulai.",

} end)
