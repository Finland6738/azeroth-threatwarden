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

	-- 1.3.0
	N1_3_0_LEGEND_T = "Legenda di dalam game",
	N1_3_0_LEGEND_L = "Arti setiap warna, ikon, dan tanda.",
	N1_3_0_LEGEND_W = "Satu halaman di Setelan menampilkan tiap tanda dengan gambar, hanya untuk yang kamu nyalakan. Belum dicoba di dalam game.",
	N1_3_0_LEGEND_1 = "Buka Setelan, lalu halaman Legenda.",
	N1_3_0_LEGEND_2 = "Atau ketik /atw legend di chat.",
	N1_3_0_WARD_T = "Jaga, status milik tank",
	N1_3_0_WARD_L = "Memegang musuh padahal bukan tank kini berarti Bahaya.",
	N1_3_0_WARD_W = "Tank yang memegang musuh dengan selisih aman membaca Jaga, bukan Aman, dengan magnet dan warna sendiri. Belum dicoba di dalam game.",
	N1_3_0_WARD_1 = "Atur peran tank, kalau tidak memegang musuh berarti Bahaya.",
	N1_3_0_WARD_2 = "Sendirian, memegang musuh itu Bahaya, tank atau bukan.",
	N1_3_0_WARD_3 = "Jika pet-mu memegangnya dan grup tanpa tank, tetap Aman.",
	N1_3_0_PLATES_T = "Papan nama addon tetap ada",
	N1_3_0_PLATES_L = "Milik game seharusnya tidak kembali saat bertarung. Belum dicoba.",

	-- 1.2.0
	N1_2_0_REPORTS_T = "Laporan punya jendela sendiri",
	N1_2_0_REPORTS_L = "Monitor tetap terbuka di sampingnya. Tiap pertarungan satu baris.",
	N1_2_0_REPORTS_W = "Pertarungan yang direkam ada di sebuah tabel, di jendela di samping Monitor. Jendela baru ini belum dicoba di dalam game.",
	N1_2_0_REPORTS_1 = "Empat ikon tiap baris: buka, replay, ekspor, hapus.",
	N1_2_0_REPORTS_2 = "Klik nama kolom untuk mengurutkan.",
	N1_2_0_REPORTS_3 = "Hapus semua… menghapus setiap rekaman, setelah satu pertanyaan.",
	N1_2_0_ESC_T = "Esc menutup satu jendela setiap kali",
	N1_2_0_ESC_L = "Yang terakhir dibuka lebih dulu, tidak lagi semuanya sekaligus.",
	N1_2_0_PLACES_T = "Analitik per tempat",
	N1_2_0_PLACES_L = "Jika game menyembunyikan nama musuh, pertarungan dikelompokkan per tempat.",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Apakah cast bisa diinterupsi?",
	N1_1_0_CASTBAR_L = "Di papan nama, warna dan simbol memberi tahu.",
	N1_1_0_CASTBAR_W = "Bar cast pada papan nama Plateswarden memberi tahu dengan warna dan simbol, jika game mengungkapnya. Belum dicoba di dalam game.",
	N1_1_0_CASTBAR_1 = "Biru, tangan: bisa diinterupsi.",
	N1_1_0_CASTBAR_2 = "Kuning, stopwatch: bisa, tetapi kemampuanmu belum siap.",
	N1_1_0_CASTBAR_3 = "Abu-abu, gembok: tidak bisa. Ungu, tanda tanya: tidak diketahui.",
	N1_1_0_COACHMAY_T = "Interupsi? saat tidak ada yang tahu",
	N1_1_0_COACHMAY_L = "Coach tidak lagi bilang kamu bisa saat hal itu tidak diketahui.",
	N1_1_0_TOOLTIPS_T = "Tooltip dalam warna tema",
	N1_1_0_TOOLTIPS_L = "Semua tooltip addon, juga milik tombol minimap.",

} end)
