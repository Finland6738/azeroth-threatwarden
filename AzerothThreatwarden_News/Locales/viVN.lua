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

	-- 0.23.1
	N0_23_1_TICKS_T = "Cập nhật trực tiếp chạy lại",
	N0_23_1_TICKS_L = "Plateswarden, độ gần và bản ghi lại tự cập nhật như cũ.",
	N0_23_1_PLATES_T = "Plateswarden: huy hiệu và dấu",
	N0_23_1_PLATES_L = "Huy hiệu tròn, đĩa nằm trên thanh, dấu raid đã trở lại.",
	N0_23_1_FONTS_T = "Phông chữ của addon",
	N0_23_1_FONTS_L = "Giờ chúng đã tải: tên tiếng Hàn và tiếng Trung sẽ hiện ra.",
	N0_23_1_LASTFIGHT_T = "Trận đánh cuối được giữ lại",
	N0_23_1_LASTFIGHT_L = "Các cửa sổ giữ dữ liệu của nó đến khi trận kế tiếp bắt đầu.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "Mỗi tính năng một công tắc",
	N0_23_0_FEATURES_L = "Tắt cái bạn không dùng: không mất gì bạn đã lưu.",
	N0_23_0_FEATURES_W = "Mỗi tính năng có công tắc riêng. Tính năng đã tắt không vẽ gì và không tốn thời gian. Dữ liệu bạn đã lưu vẫn còn.",
	N0_23_0_FEATURES_1 = "Mở cửa sổ cài đặt, rồi trang Tính năng.",
	N0_23_0_FEATURES_2 = "Tắt một tính năng bằng công tắc của nó và bật lại bất cứ lúc nào.",
	N0_23_0_FEATURES_3 = "Công tắc bị mờ cho biết vì sao không dùng được.",
	N0_23_0_ANNOUNCE_T = "Thông báo CC",
	N0_23_0_ANNOUNCE_L = "Tùy chọn: luôn tắt cho đến khi bạn bật.",
	N0_23_0_ANNOUNCE_W = "Một tin nhắn chat gửi nhóm hoặc raid cho mỗi lần bạn bị CC, nếu trò chơi báo cho addon. Người khác đọc được.",
	N0_23_0_ANNOUNCE_1 = "Đánh dấu “Báo cho nhóm khi tôi bị khống chế (CC)”.",
	N0_23_0_ANNOUNCE_2 = "Chọn kênh: “Tổ đội hoặc raid” hoặc “Nói” (chỉ trong phó bản).",
	N0_23_0_ANNOUNCE_3 = "Chi tiết thêm chỉ được thêm khi trò chơi cho phép đọc.",
	N0_23_0_POOL_T = "Cảnh báo: sát thương dưới chân",
	N0_23_0_POOL_L = "Tắt cho đến khi bạn bật. Chỉ là phỏng đoán, không phải phát hiện.",
} end)
