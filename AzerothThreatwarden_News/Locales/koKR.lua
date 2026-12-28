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

	-- 1.2.0
	N1_2_0_REPORTS_T = "보고서에 전용 창이 생겼습니다",
	N1_2_0_REPORTS_L = "모니터는 옆에 열려 있고, 전투마다 한 줄입니다.",
	N1_2_0_REPORTS_W = "기록한 전투가 모니터 옆 창의 표에 나옵니다. 새 창은 아직 게임에서 시험하지 않았습니다.",
	N1_2_0_REPORTS_1 = "줄마다 아이콘 네 개: 열기, 다시 보기, 내보내기, 삭제.",
	N1_2_0_REPORTS_2 = "열 이름을 클릭하면 정렬됩니다.",
	N1_2_0_REPORTS_3 = "모두 삭제…는 한 번 물은 뒤 모든 기록을 지웁니다.",
	N1_2_0_ESC_T = "Esc는 창을 하나씩 닫습니다",
	N1_2_0_ESC_L = "마지막에 연 창부터, 한꺼번에 닫지 않습니다.",
	N1_2_0_PLACES_T = "장소별 분석",
	N1_2_0_PLACES_L = "게임이 적 이름을 숨기면 전투를 장소별로 묶습니다.",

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

} end)
