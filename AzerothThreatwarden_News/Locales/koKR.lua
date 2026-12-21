-- Korean news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("koKR", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "새 소식",
	NEWS_SUMMARY = "요약",
	NEWS_SKIPPED = "건너뛴 버전:",
	NEWS_OTHERS = "다른 버전:",
	NEWS_OPEN = "설정 열기",
	NEWS_TIP_CLOSE = "닫기",
	NEWS_TIP_BACK = "뒤로",
	NEWS_TIP_NEXT = "다음",
	NEWS_TIP_DONE = "완료",

	-- 0.24.0
	N0_24_0_NEWS_T = "업데이트 후 새 소식",
	N0_24_0_NEWS_L = "업데이트 후 조용한 순간에 한 번 표시됩니다.",
	N0_24_0_NEWS_W = "업데이트 후 무엇이 바뀌었는지 창이 알려 줍니다. 한 번만 열리며 전투 중이나 인스턴스에서는 열리지 않습니다.",
	N0_24_0_NEWS_1 = "요약을 읽고 항목을 눌러 자세히 보세요.",
	N0_24_0_NEWS_2 = "정보 페이지의 새 소식 버튼으로 다시 열 수 있습니다.",
	N0_24_0_NEWS_3 = "기능 페이지의 스위치로 끌 수 있습니다.",
	N0_24_0_GROUPPLACE_T = "파티 거리: 위치 선택",
	N0_24_0_GROUPPLACE_L = "이제 자원 바 안에 표시됩니다. 아래나 오른쪽 위도 고를 수 있습니다.",
	N0_24_0_PLATESCALE_T = "이름표 크기 자유 조절",
	N0_24_0_PLATESCALE_L = "절반부터 두 배까지, Plateswarden 카드에서 조절합니다.",
	N0_24_0_LEVELS_T = "적 레벨을 WoW처럼 색으로 표시",
	N0_24_0_LEVELS_L = "회색, 녹색, 노랑, 주황, 빨강, 그리고 가장 위는 보라.",

	-- 0.23.1
	N0_23_1_TICKS_T = "실시간 갱신이 다시 작동",
	N0_23_1_TICKS_L = "Plateswarden, 근접 신호, 기록이 다시 갱신됩니다.",
	N0_23_1_PLATES_T = "Plateswarden: 배지와 징표",
	N0_23_1_PLATES_L = "둥근 배지, 막대 위의 원판, 공격대 징표가 돌아왔습니다.",
	N0_23_1_FONTS_T = "애드온 자체 글꼴",
	N0_23_1_FONTS_L = "이제 불러와집니다. 한국어와 중국어 이름이 표시될 것입니다.",
	N0_23_1_LASTFIGHT_T = "마지막 전투가 남습니다",
	N0_23_1_LASTFIGHT_L = "다음 전투가 시작될 때까지 창이 그 데이터를 유지합니다.",

	-- 0.23.0
	N0_23_0_FEATURES_T = "기능마다 스위치 하나",
	N0_23_0_FEATURES_L = "쓰지 않는 것은 끄세요. 저장한 것은 사라지지 않습니다.",
	N0_23_0_FEATURES_W = "기능마다 자체 스위치가 있습니다. 꺼진 기능은 아무것도 그리지 않고 시간도 쓰지 않습니다. 저장한 내용은 그대로입니다.",
	N0_23_0_FEATURES_1 = "설정 창을 열고 기능 페이지로 가세요.",
	N0_23_0_FEATURES_2 = "스위치로 기능을 끄고, 언제든 다시 켤 수 있습니다.",
	N0_23_0_FEATURES_3 = "흐려진 스위치는 사용할 수 없는 이유를 알려 줍니다.",
	N0_23_0_ANNOUNCE_T = "군중 제어(CC) 알림",
	N0_23_0_ANNOUNCE_L = "선택 사항: 직접 켜기 전까지 꺼져 있습니다.",
	N0_23_0_ANNOUNCE_W = "CC에 걸릴 때마다 파티나 공격대 채팅으로 메시지 하나를 보냅니다(게임이 애드온에 알려 줄 때). 다른 사람이 읽을 수 있습니다.",
	N0_23_0_ANNOUNCE_1 = "\"CC에 걸리면 파티에 알리기\"를 체크하세요.",
	N0_23_0_ANNOUNCE_2 = "채널을 고르세요: \"파티 또는 공격대\" 또는 \"일반 대화\"(인스턴스에서만).",
	N0_23_0_ANNOUNCE_3 = "게임이 읽게 허용하는 곳에서만 세부 정보가 더해집니다.",
	N0_23_0_POOL_T = "알림: 발밑 피해",
	N0_23_0_POOL_L = "직접 켜기 전까지 꺼져 있습니다. 추측이며 감지가 아닙니다.",
} end)
