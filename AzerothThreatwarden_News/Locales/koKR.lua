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

	-- 1.1.0
	N1_1_0_CASTBAR_T = "이 시전을 차단할 수 있나요?",
	N1_1_0_CASTBAR_L = "이름표에서 색과 기호로 알려 줍니다.",
	N1_1_0_CASTBAR_W = "Plateswarden 이름표의 시전 바가 색과 기호로 알려 줍니다. 게임이 알려 줄 때만 가능합니다. 아직 게임에서 시험하지 않았습니다.",
	N1_1_0_CASTBAR_1 = "파랑, 손: 차단할 수 있습니다.",
	N1_1_0_CASTBAR_2 = "노랑, 초시계: 차단할 수 있지만 내 기술이 준비되지 않았습니다.",
	N1_1_0_CASTBAR_3 = "회색, 자물쇠: 차단할 수 없습니다. 보라, 물음표: 알 수 없습니다.",
	N1_1_0_COACHMAY_T = "아무도 모를 때는 '차단?'",
	N1_1_0_COACHMAY_L = "알 수 없을 때 Coach가 차단할 수 있다고 말하지 않습니다.",
	N1_1_0_TOOLTIPS_T = "테마 색의 툴팁",
	N1_1_0_TOOLTIPS_L = "애드온의 모든 툴팁, 미니맵 버튼의 툴팁도 포함됩니다.",

	-- 1.0.0
	N1_0_0_V1_T = "1.0.0 버전: 모든 기능",
	N1_0_0_V1_L = "모든 기능이 애드온에 들어 있습니다. 일부는 아직 게임에서 시험하지 않았습니다.",
	N1_0_0_TIMETOPULL_T = "풀링까지 시간, Dungeon Focus에서",
	N1_0_0_TIMETOPULL_L = "예측: 몹의 주인이 언제 바뀔 수 있는지, 최대 10초.",
	N1_0_0_PREAGGRO_T = "풀링 전에 적 세기",
	N1_0_0_PREAGGRO_L = "추측이며, Dungeon Focus에서 켜기 전까지 꺼져 있습니다.",
	N1_0_0_COACHFLEE_T = "신호: 도망칠 수 있음",
	N1_0_0_COACHFLEE_L = "지금은 표시되지 않음: 게임 내 확인을 기다립니다.",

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

} end)
