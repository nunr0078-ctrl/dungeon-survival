-- 퀘스트 데이터 (기획서 「로드맵」 1단계 5번)
-- 초보자 퀘스트: 전직하면 바로 시작. 스킬 써 보기 → 구르기 → 1층에서 몬스터 3마리 → 교관에게 보고.
-- 보상: 1~3단계는 단계마다 1만 G, 마지막 보고 때 5만 G + 체력 물약 5개 + 칭호 「새내기 탐험가」.
local Quests = {}

Quests.beginner = {
	name = "초보자 퀘스트",
	steps = {
		{ id = "skill", title = "스킬 써 보기", event = "skill", need = 1, gold = 10000 },
		{ id = "dodge", title = "구르기", event = "dodge", need = 1, gold = 10000 },
		{ id = "hunt", title = "1층에서 몬스터 사냥", event = "kill", need = 3, gold = 10000 },
		{ id = "report", title = "교관에게 보고", event = "report", need = 1 },
	},
	final = { gold = 50000, items = { hp_potion = 5 }, title = "새내기 탐험가" },
}

-- 아이템 이름(가방이 생기기 전까지 알림 표시용)
Quests.ITEM_NAMES = {
	hp_potion = "체력 물약",
}

return Quests
