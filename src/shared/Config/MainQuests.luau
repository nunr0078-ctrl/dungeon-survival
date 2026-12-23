-- 메인 퀘스트(12-23 사용자 확정) — 초보자 퀘스트를 끝낸 뒤 Lv 10·20·30·40·50 마다 교관이 큰 묶음을 주고, 사이 5레벨마다 「작은 부름」
--   근거: docs/research/2026-12-23_quest_flow.md · 표와 이유: docs/PLAN.md ①
--   규칙: 이미 한 것은 바로 완료 · 순서는 자유(교관 보고만 마지막) · 파티를 강제하지 않음 · 장비는 안 줌 · 대사는 두 줄까지
--   한 묶음 경험치 = 다음 구간 절반까지(10→16 · 20→26 · 30→36 · 40→46), 보고할 때 한꺼번에
-- steps: ev = 서버 MainQuestService.event 이름(arg 가 있으면 그것만) / auto = 저장된 값으로 바로 아는 것(CHECK)
--   target: "npc:<id>" · "npc:race"(내 종족 스승) · "gate"(던전 입구) · "instructor" · say = 들렀을 때 그 NPC 가 하는 말
-- 교관이 하는 말은 Config/MainQuestLines
local MainQuests = {}

MainQuests.BIG = { 10, 20, 30, 40, 50 }

MainQuests.list = {
	{
		id = "m5", lv = 5, small = true, name = "기록하는 자", unlock = "도감",
		exp = 60, gold = 8000,
		steps = {
			{ id = "library", title = "도서관 오르벨 만나기", ev = "talk", arg = "Librarian", target = "npc:Librarian",
				say = "길드에서 오셨군요. 쓰러뜨린 몬스터는 전부 이 책에 기록돼요. 한 곳을 다 채우면 사례를 드릴게요." },
		},
	},
	{
		id = "m10", lv = 10, name = "첫 장비", unlock = "대장간 · 거래소",
		exp = 14000, gold = 60000, soul = 2, title = "견습 탐험가",
		steps = {
			{ id = "gear", title = "대장간에서 장비 하나 사거나 만들기", ev = "gear", target = "npc:Smith" },
			{ id = "broker", title = "거래소 페릭스 만나기", ev = "talk", arg = "Broker", target = "npc:Broker",
				say = "길드에서 보낸 새 얼굴이군. 안 쓰는 물건은 값을 정해 맡기게. 모든 마을의 탐험가가 보게 되지." },
			{ id = "elite", title = "정예(◆) 2마리 쓰러뜨리기", ev = "elite", need = 2, target = "gate" },
			{ id = "floor3", title = "3층 순례자의 길 밟기", auto = "floor", arg = 3, target = "gate" },
			{ id = "report", title = "교관에게 보고", report = true, target = "instructor" },
		},
	},
	{
		id = "m15", lv = 15, small = true, name = "빛나는 것", unlock = "정수",
		exp = 310, gold = 25000,
		steps = {
			{ id = "temple", title = "신전 아델린 만나기", ev = "talk", arg = "Priest", target = "npc:Priest",
				say = "몬스터가 떨어뜨리는 빛이 정수예요. 흡수하면 그 힘을 쓸 수 있고, 여기서 더 단련할 수도 있어요." },
			{ id = "essence1", title = "정수 하나 흡수하기", auto = "essence", need = 1, target = "gate" },
		},
	},
	{
		id = "m20", lv = 20, name = "정수의 힘", unlock = "강화 · 필드 보스",
		exp = 35000, gold = 150000, soul = 3, title = "정식 탐험가",
		steps = {
			{ id = "essence2", title = "정수 두 칸 채우기", auto = "essence", need = 2, target = "gate" },
			{ id = "weapon5", title = "볼그림에게 무기 +5", auto = "weapon", need = 5, target = "npc:Smith" },
			{ id = "floor4", title = "4층 천공의 탑 오르기", auto = "floor", arg = 4, target = "gate" },
			{ id = "ifrit", title = "5층 이프리트 쓰러뜨리기", auto = "kill", arg = "Ifrit", target = "gate" },
			{ id = "report", title = "교관에게 보고", report = true, target = "instructor" },
		},
	},
	{
		id = "m25", lv = 25, small = true, name = "길드의 일", unlock = "의뢰",
		exp = 700, gold = 60000,
		steps = {
			{ id = "request", title = "길드 의뢰 하나 끝내기", ev = "request", target = "instructor" },
		},
	},
	{
		id = "m30", lv = 30, name = "피의 힘", unlock = "종족 강화 · 균열",
		exp = 63000, gold = 300000, soul = 4, title = "중견 탐험가",
		steps = {
			{ id = "raceNpc", title = "내 종족 스승 만나기", ev = "talk", arg = "race", target = "npc:race" },
			{ id = "race1", title = "종족 강화 1단계", auto = "race", need = 1, target = "npc:race" },
			-- 균열은 층마다 3%라 운에 막힌다 → 이 단계가 남아 있는 동안은 다음에 들어서는 층(1~7층)에서 반드시 하나 열림(RiftOpen.promise)
			{ id = "rift", title = "균열 한 번 들어가기", ev = "rift", target = "gate" },
			{ id = "siren", title = "6층 세이렌 여왕 쓰러뜨리기", auto = "kill", arg = "SirenQueen", target = "gate" },
			{ id = "report", title = "교관에게 보고", report = true, target = "instructor" },
		},
	},
	{
		id = "m35", lv = 35, small = true, name = "손에 익은 것", unlock = "제작",
		exp = 1200, gold = 120000,
		steps = {
			{ id = "craft", title = "소재로 장비 하나 만들기", ev = "craft", target = "npc:Smith" },
		},
	},
	{
		id = "m40", lv = 40, name = "깊은 곳", unlock = "정수 강화 · 순위",
		exp = 97000, gold = 600000, soul = 5, title = "심층 탐험가",
		steps = {
			{ id = "essence3", title = "정수 세 칸 채우기", auto = "essence", need = 3, target = "gate" },
			{ id = "essEnh", title = "신전에서 정수 +1", auto = "essEnh", need = 1, target = "npc:Priest" },
			{ id = "hall", title = "명예의 전당 가렛 만나기", ev = "talk", arg = "HallKeeper", target = "npc:HallKeeper",
				say = "저 받침대 위가 이 도시 최고들의 자리라네. 깊은 층을 깨다 보면 자네 이름도 오를 걸세." },
			{ id = "floor9", title = "9층 별무덤 밟기", auto = "floor", arg = 9, target = "gate" },
			{ id = "report", title = "교관에게 보고", report = true, target = "instructor" },
		},
	},
	{
		id = "m45", lv = 45, small = true, name = "벽에 붙은 얼굴", unlock = "약탈자 · 현상금",
		exp = 1800, gold = 250000,
		steps = {
			{ id = "bounty", title = "현상수배소 카일 만나기", ev = "talk", arg = "BountyClerk", target = "npc:BountyClerk",
				say = "하드 던전에선 몬스터보다 사람을 조심해. 먼저 치는 놈은 약탈자가 되고, 여기 얼굴이 붙지." },
		},
	},
	{
		id = "m50", lv = 50, name = "심연", unlock = "하드 던전",
		exp = 0, gold = 1000000, soul = 10, title = "숙련된 탐험가",
		steps = {
			{ id = "abyss", title = "10층 심연 끝까지 깨기", auto = "clear", need = 1, target = "gate" },
			{ id = "report", title = "교관에게 보고", report = true, target = "instructor" },
		},
	},
}

-- 칭호 순서(새 칭호를 얻으면, 달고 있던 게 이 줄의 앞 칭호일 때만 바꿔 단다 — 직접 고른 다른 칭호는 그대로)
MainQuests.TITLES = { "새내기 탐험가" }

for i, q in MainQuests.list do
	q.index = i
	for _, s in q.steps do
		s.need = s.need or 1
	end
	if q.title then
		table.insert(MainQuests.TITLES, q.title)
	end
end

-- 창 위쪽 숫자 칸(10·20·30·40·50) 가운데 이 묶음이 들어가는 자리
function MainQuests.slotOf(q): number
	return math.clamp(math.ceil(q.lv / 10), 1, #MainQuests.BIG)
end

function MainQuests.stepProg(prog, step): number
	return math.min(step.need, (prog and prog[step.id]) or 0)
end

-- 보고만 남았나
function MainQuests.ready(q, prog): boolean
	for _, s in q.steps do
		if not s.report and MainQuests.stepProg(prog, s) < s.need then
			return false
		end
	end
	return true
end

return MainQuests
