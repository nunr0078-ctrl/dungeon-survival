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
	version = 3, -- 단계 구성이 바뀌면 올린다(옛 진행은 QuestService 가 옮김)
	steps = {
		{ id = "smith", title = "대장장이 볼그림에게 첫 무기 받기", event = "firstWeapon", need = 1, gold = 5000, target = "npc:Smith" },
		{ id = "equip", title = "장비창(K)을 열어 무기 확인하기", event = "ui_equip", need = 1, gold = 3000 },
		{ id = "shop", title = "잡화상 하르만에게 물약 받기", event = "talk_Merchant", need = 1, gold = 3000, target = "npc:Merchant" },
		{ id = "bag", title = "가방(I)을 열어 물약 확인하기", event = "ui_bag", need = 1, gold = 3000 },
		{ id = "temple", title = "신전 사제 아델린에게 인사하기", event = "talk_Priest", need = 1, gold = 3000, target = "npc:Priest" },
		{ id = "library", title = "도서관 사서 오르벨에게 인사하기", event = "talk_Librarian", need = 1, gold = 3000, target = "npc:Librarian" },
		{ id = "hall", title = "명예의 전당 가렛에게 인사하기", event = "talk_HallKeeper", need = 1, gold = 3000, target = "npc:HallKeeper" },
		{ id = "skill", title = "스킬 써 보기 (1번 칸)", event = "skill", need = 1, gold = 3000 },
		{ id = "dodge", title = "구르기 (Q)", event = "dodge", need = 1, gold = 3000 },
		{ id = "enter", title = "던전 입구 포탈로 1층에 들어가기", event = "enterDungeon", need = 1, gold = 5000, target = "gate" },
		{ id = "hunt", title = "던전에서 몬스터 사냥", event = "kill", need = 5, gold = 10000, target = "gate" },
		{ id = "report", title = "교관에게 보고", event = "report", need = 1, target = "instructor" },
	},
	final = { gold = 50000, items = { hp_potion = 5 }, title = "새내기 탐험가" },
	-- 상점 단계에서 하르만이 주는 물약
	shopGift = { hp_potion = 3 },
	-- 조작 안내판을 띄우는 단계(12-10: 스킬·구르기는 던전 들어가기 전 마을에서, 사냥은 던전 안)
	guideSteps = { skill = true, dodge = true, hunt = true },
}

return Quests
