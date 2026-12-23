-- 퀘스트 데이터 (기획서 「로드맵」 1단계 5번 → 12-10 사용자: 튜토리얼을 더 세부적이고 길게, 최소 5분)
-- 초보자 퀘스트: 전직하면 바로 시작(12-23 8단계로 줄임 — 아래 steps 설명).
-- event: 서버 QuestService.progress 로 들어오는 사건 이름. target: 목표 표식(Guide.luau)
--   "npc:<id>" = 마을 NPC 자리, "gate" = 광장에 있을 때 던전 입구, "instructor" = 내 직업 교관
-- 보상: 단계마다 골드 조금, 마지막 보고 때 5만 G + 체력 물약 5개 + 칭호 「새내기 탐험가」.
local Quests = {}

Quests.beginner = {
	name = "초보자 퀘스트",
	version = 5, -- 단계 구성이 바뀌면 올린다(옛 진행은 QuestService 가 옮김)
	-- 12-23 사용자 「튜토리얼 자체가 큰 문제 · 말이 너무 길다 · 짧고 굵게」: 17단계 → 8단계. 첫 사냥이 14번째였던 것을 5번째로
	--   무기 → 끼우기 → 스킬 하나 → 던전 → 다섯 마리(마석 확정) → 팔기 → 강화(마석은 볼그림이 대 줌) → 보고
	--   뺀 것: 물약 받기·R 칸 넣기(첫 무기와 함께 자동으로) · 신전·도서관·명예의 전당 들르기(필요해질 때 한 줄 안내) ·
	--          스킬 바에 넣기(배우면 저절로 들어감) · 스킬·구르기·달리기 연습(던전 안 조작 안내판으로)
	--   안내 화면 = 시안 B(누를 곳만 밝게 · 나머지 어둡게 + 아래 NPC 대사) — TutorCoach.luau
	steps = {
		{ id = "smith", title = "대장간에서 첫 무기 받기", event = "firstWeapon", need = 1, gold = 5000, target = "npc:Smith" },
		{ id = "equip", title = "무기 끼우기 (K)", event = "equipWeapon", need = 1, gold = 3000 },
		{ id = "learn", title = "스킬 하나 배우기", event = "skillLearn", need = 1, gold = 3000 },
		{ id = "enter", title = "던전 들어가기", event = "enterDungeon", need = 1, gold = 5000, target = "gate" },
		{ id = "hunt", title = "몬스터 5마리 잡기", event = "kill", need = 5, gold = 10000, target = "gate" },
		{ id = "sell", title = "하르만에게 마석 팔기", event = "sell", need = 1, gold = 5000, target = "npc:Merchant" },
		{ id = "enhance", title = "볼그림에게 무기 강화", event = "enhance", need = 1, gold = 10000, target = "npc:Smith" },
		{ id = "report", title = "교관에게 보고", event = "report", need = 1, target = "instructor" },
	},
	-- 옛 4판(17단계) 진행 → 새 단계. 18 = 끝낸 사람
	fromV4 = { 1, 2, 3, 3, 3, 3, 3, 3, 4, 4, 4, 4, 4, 5, 6, 7, 8 },
	final = { gold = 50000, items = { hp_potion = 5 }, title = "새내기 탐험가" },
	-- 첫 무기와 함께 주는 물약(R 칸에 저절로 들어감)
	starterGift = { hp_potion = 3 },
	-- 조작 안내판을 띄우는 단계(12-10: 스킬·구르기는 던전 들어가기 전 마을에서, 사냥은 던전 안)
	guideSteps = { hunt = true },
}

return Quests
