-- Vietnamese news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("viVN", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Có gì mới",
	NEWS_SUMMARY = "Tóm tắt",
	NEWS_SKIPPED = "Phiên bản đã bỏ qua:",
	NEWS_OTHERS = "Phiên bản khác:",
	NEWS_OPEN = "Mở cài đặt",
	NEWS_TIP_CLOSE = "Đóng",
	NEWS_TIP_BACK = "Quay lại",
	NEWS_TIP_NEXT = "Tiếp",
	NEWS_TIP_DONE = "Xong",

	-- 1.2.0
	N1_2_0_REPORTS_T = "Báo cáo có cửa sổ riêng",
	N1_2_0_REPORTS_L = "Theo dõi vẫn mở bên cạnh. Mỗi trận là một dòng.",
	N1_2_0_REPORTS_W = "Các trận đã ghi nằm trong một bảng, ở cửa sổ bên cạnh Theo dõi. Cửa sổ mới chưa được thử trong trò chơi.",
	N1_2_0_REPORTS_1 = "Bốn biểu tượng mỗi dòng: mở, phát lại, xuất, xóa.",
	N1_2_0_REPORTS_2 = "Nhấp vào tên cột để sắp xếp.",
	N1_2_0_REPORTS_3 = "Xóa tất cả… xóa mọi bản ghi, sau một câu hỏi.",
	N1_2_0_ESC_T = "Esc đóng từng cửa sổ một",
	N1_2_0_ESC_L = "Cửa sổ mở sau cùng đóng trước, không còn đóng hết cùng lúc.",
	N1_2_0_PLACES_T = "Phân tích theo nơi",
	N1_2_0_PLACES_L = "Khi trò chơi ẩn tên kẻ địch, các trận được nhóm theo nơi.",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Có ngắt được phép này không?",
	N1_1_0_CASTBAR_L = "Trên thanh tên, một màu và một biểu tượng cho biết.",
	N1_1_0_CASTBAR_W = "Thanh niệm phép trên thanh tên của Plateswarden cho biết bằng màu và biểu tượng, nếu trò chơi tiết lộ. Chưa thử trong trò chơi.",
	N1_1_0_CASTBAR_1 = "Xanh dương, bàn tay: có thể ngắt được.",
	N1_1_0_CASTBAR_2 = "Vàng, đồng hồ bấm giờ: ngắt được, nhưng kỹ năng của bạn chưa sẵn sàng.",
	N1_1_0_CASTBAR_3 = "Xám, ổ khóa: không ngắt được. Tím, dấu hỏi: không rõ.",
	N1_1_0_COACHMAY_T = "Ngắt phép? khi không ai biết",
	N1_1_0_COACHMAY_L = "Coach không còn nói bạn có thể ngắt khi điều đó không rõ.",
	N1_1_0_TOOLTIPS_T = "Chú giải theo màu của chủ đề",
	N1_1_0_TOOLTIPS_L = "Mọi chú giải của addon, cả của nút bản đồ nhỏ.",

	-- 1.0.0
	N1_0_0_V1_T = "Phiên bản 1.0.0: mọi chức năng",
	N1_0_0_V1_L = "Mọi chức năng đều có trong addon. Một số chưa được thử trong trò chơi.",
	N1_0_0_TIMETOPULL_T = "Thời gian đến pull, trong Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "Dự đoán: khi nào một quái có thể đổi người giữ, tối đa 10 giây.",
	N1_0_0_PREAGGRO_T = "Đếm kẻ địch trước pull",
	N1_0_0_PREAGGRO_L = "Phỏng đoán, tắt cho đến khi bạn bật trong Dungeon Focus.",
	N1_0_0_COACHFLEE_T = "Tín hiệu: có thể bỏ chạy",
	N1_0_0_COACHFLEE_L = "Tạm thời im lặng: chờ kiểm tra trong trò chơi.",

} end)
