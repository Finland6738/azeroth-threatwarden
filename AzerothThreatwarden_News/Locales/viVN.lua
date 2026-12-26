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

	-- 0.24.0
	N0_24_0_NEWS_T = "Có gì mới sau khi cập nhật",
	N0_24_0_NEWS_L = "Hiện một lần sau khi cập nhật, vào lúc yên tĩnh.",
	N0_24_0_NEWS_W = "Sau khi cập nhật, một cửa sổ cho bạn biết điều gì đã đổi. Nó mở một lần, không bao giờ trong giao tranh hay trong phó bản.",
	N0_24_0_NEWS_1 = "Đọc phần tóm tắt và bấm vào một mục để xem thêm.",
	N0_24_0_NEWS_2 = "Mở lại bằng nút Có gì mới ở trang Thông tin.",
	N0_24_0_NEWS_3 = "Tắt nó bằng công tắc ở trang Tính năng.",
	N0_24_0_GROUPPLACE_T = "Khoảng cách nhóm: chọn vị trí",
	N0_24_0_GROUPPLACE_L = "Giờ nằm trong thanh tài nguyên; hoặc bên dưới, hoặc phía trên bên phải.",
	N0_24_0_PLATESCALE_T = "Kích thước tự do của thanh tên",
	N0_24_0_PLATESCALE_L = "Từ một nửa đến gấp đôi, trong thẻ Plateswarden.",
	N0_24_0_LEVELS_T = "Cấp độ kẻ địch có màu như trong WoW",
	N0_24_0_LEVELS_L = "Xám, xanh lá, vàng, cam, đỏ và trên cùng là tím.",

} end)
