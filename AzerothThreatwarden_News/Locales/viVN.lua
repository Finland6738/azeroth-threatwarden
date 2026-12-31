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

	-- 1.3.0
	N1_3_0_LEGEND_T = "Chú giải ngay trong trò chơi",
	N1_3_0_LEGEND_L = "Ý nghĩa của từng màu, biểu tượng và dấu.",
	N1_3_0_LEGEND_W = "Một trang trong Cài đặt cho thấy từng cái kèm hình, chỉ với những gì bạn đang bật. Chưa thử trong trò chơi.",
	N1_3_0_LEGEND_1 = "Mở Cài đặt, rồi trang Chú giải.",
	N1_3_0_LEGEND_2 = "Hoặc gõ /atw legend vào khung chat.",
	N1_3_0_WARD_T = "Canh giữ, trạng thái của tank",
	N1_3_0_WARD_L = "Giữ kẻ địch mà không phải tank giờ là Nguy hiểm.",
	N1_3_0_WARD_W = "Tank giữ kẻ địch còn dư khoảng cách sẽ thấy Canh giữ thay vì An toàn, với nam châm và màu riêng. Chưa thử trong trò chơi.",
	N1_3_0_WARD_1 = "Đặt vai trò tank, nếu không giữ kẻ địch là Nguy hiểm.",
	N1_3_0_WARD_2 = "Khi một mình, giữ kẻ địch là Nguy hiểm, dù là tank.",
	N1_3_0_WARD_3 = "Thú cưng giữ nó và nhóm không có tank thì vẫn An toàn.",
	N1_3_0_PLATES_T = "Thanh tên của addon được giữ",
	N1_3_0_PLATES_L = "Thanh của trò chơi không nên trở lại khi giao chiến. Chưa thử.",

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

} end)
