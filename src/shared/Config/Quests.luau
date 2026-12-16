-- 퀘스트 데이터 (기획서 「로드맵」 1단계 5번 → 12-10 사용자: 튜토리얼을 더 세부적이고 길게, 최소 5분)
-- 초보자 퀘스트: 전직하면 바로 시작.
--   마을 한 바퀴(대장간 첫 무기 → 장비창 → 상점 물약 → 가방 → 신전 → 도서관 → 명예의 전당)
--   → 스킬 써 보기 → 구르기(이때 조작 안내판) → 던전 1층 들어가기 → 몬스터 5마리 사냥 → 교관에게 보고.
--   (12-10 사용자: 허수아비 연습·정수 흡수는 뺌 / 2차: 스킬·구르기는 들어가기 전에, 들어가서 5마리 사냥)
-- event: 서버 QuestService.progress 로 들어오는 사건 이름. target: 목표 표식(Guide.luau)
--   "npc:<id>" = 마을 NPC 자리, "gate" = 광장에 있을 때 던전 입구, "instructor" = 내 직업 교관
-- 보상: 단계마다 골드 조금, 마지막 보고 때 5만 G + 체력 물약 5개 + 칭호 「새내기 탐험가」.
local Quests = {}

Quests.beginner = {
	name = "초보자 퀘스트",
	version = 4, -- 단계 구성이 바뀌면 올린다(옛 진행은 QuestService 가 옮김)
	-- 12-16 밤 사용자 확정 순서: 첫 무기 → 가방에서 직접 착용 → 물약 받아 R 칸에 넣기 → 신전·도서관·명예의 전당은 가 보기만(짧게)
	--   → 스킬 배우기 → 스킬 바에 넣기 → 써 보기·구르기·달리기 → 던전 1층 사냥 → 하르만에게 팔기 → 볼그림에게 강화 → 교관 보고
	--   안내 화면 = 시안 B(누를 곳만 밝게 · 나머지 어둡게 + 아래 NPC 대사) — TutorCoach.luau
	steps = {
		{ id = "smith", title = "대장장이 볼그림에게 첫 무기 받기", event = "firstWeapon", need = 1, gold = 5000, target = "npc:Smith" },
		{ id = "equip", title = "장비창(K)에서 받은 무기 끼우기", event = "equipWeapon", need = 1, gold = 3000 },
		{ id = "shop", title = "잡화상 하르만에게 물약 받기", event = "talk_Merchant", need = 1, gold = 3000, target = "npc:Merchant" },
		{ id = "quick", title = "가방에서 물약을 R 칸에 넣기", event = "quickSet", need = 1, gold = 3000 },
		{ id = "temple", title = "신전에 들러 보기", event = "visit_Priest", need = 1, gold = 2000, target = "npc:Priest" },
		{ id = "library", title = "도서관에 들러 보기", event = "visit_Librarian", need = 1, gold = 2000, target = "npc:Librarian" },
		{ id = "hall", title = "명예의 전당에 들러 보기", event = "visit_HallKeeper", need = 1, gold = 2000, target = "npc:HallKeeper" },
		{ id = "learn", title = "스킬 창에서 스킬 배우기", event = "skillLearn", need = 1, gold = 3000 },
		{ id = "slot", title = "배운 스킬을 스킬 바에 넣기", event = "skillSlot", need = 1, gold = 3000 },
		{ id = "skill", title = "스킬 써 보기", event = "skill", need = 1, gold = 3000 },
		{ id = "dodge", title = "구르기 (Q)", event = "dodge", need = 1, gold = 2000 },
		{ id = "sprint", title = "달리기 (Ctrl 누른 채 이동)", event = "sprint", need = 1, gold = 2000 },
		{ id = "enter", title = "던전 입구 포탈로 1층에 들어가기", event = "enterDungeon", need = 1, gold = 5000, target = "gate" },
		{ id = "hunt", title = "던전에서 몬스터 사냥", event = "kill", need = 5, gold = 10000, target = "gate" },
		{ id = "sell", title = "광장의 하르만에게 마석 팔기", event = "sell", need = 1, gold = 3000, target = "npc:Merchant" },
		{ id = "enhance", title = "볼그림에게 장비 강화 한 번", event = "enhance", need = 1, gold = 5000, target = "npc:Smith" },
		{ id = "report", title = "교관에게 보고", event = "report", need = 1, target = "instructor" },
	},
	final = { gold = 50000, items = { hp_potion = 5 }, title = "새내기 탐험가" },
	-- 상점 단계에서 하르만이 주는 물약
	shopGift = { hp_potion = 3 },
	-- 조작 안내판을 띄우는 단계(12-10: 스킬·구르기는 던전 들어가기 전 마을에서, 사냥은 던전 안)
	guideSteps = { skill = true, dodge = true, sprint = true, hunt = true },
}

return Quests
