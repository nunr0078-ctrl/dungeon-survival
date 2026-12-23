-- 메인 퀘스트(12-23 사용자 확정) — 초보자 퀘스트를 끝낸 뒤 Lv 10·20·30·40·50 마다 교관이 큰 묶음을 주고, 사이 5레벨마다 「작은 부름」
--   근거: docs/research/2026-12-23_quest_flow.md · 표와 이유: docs/PLAN.md ①
--   규칙: 이미 한 것은 바로 완료 · 순서는 자유(교관 보고만 마지막) · 파티를 강제하지 않음 · 장비는 안 줌 · 대사는 두 줄까지
--   한 묶음 경험치 = 다음 구간 절반까지(10→16 · 20→26 · 30→36 · 40→46), 보고할 때 한꺼번에
-- steps: ev = 서버 MainQuestService.event 이름(arg 가 있으면 그것만) / auto = 저장된 값으로 바로 아는 것(CHECK)
--   target: "npc:<id>" · "npc:race"(내 종족 스승) · "gate"(던전 입구) · "instructor" · say = 들렀을 때 그 NPC 가 하는 말
-- 교관이 하는 말은 Config/MainQuestLines
-- 부탁(favor, 12-23 사용자 「튜토리얼 끝나면 여기 뭐가 있는지 최대한 빨리 소개 — 교관이 가 보라 하면 마침 그 NPC 가 도와 달라고」):
--   12-23 사용자 「교관이 한 명씩 지정해서 『사서가 고민이 있다던데 한번 가 봐라』」 → NPC 한 명 = 한 묶음(send). 교관이 보내고, NPC 에게 알리면 끝 → 다시 교관이 다음 사람을 짚어 줌
--   한 단계가 세 토막: 만나기(1) → 해 주기(2) → 돌아가 알리기(3). prog[id] = 지난 토막 수, prog[id .. "_n"] = 사건으로 세는 수
--   task = { kind, need, title } — kinds(도감에 남은 서로 다른 몬스터) · stone(마석 등급 g, 건넴) · mat(아무 소재, 건넴) · floor(층) · elite(사건) · deliver(to = 받을 NPC, 거기서 끝)
--   hello = 여기가 뭐 하는 곳인지 · ask = 부탁 · thanks = 고맙다는 말
local MainQuests = {}

MainQuests.BIG = { 10, 20, 30, 40, 50 }

MainQuests.list = {
	{
		id = "f1", lv = 1, num = 1, send = true, name = "사서의 고민", unlock = "도서관", exp = 100, gold = 8000, item = { "hp_potion", 3 },
		steps = { 
			{ id = "library", favor = true, npc = "Librarian", title = "도서관 오르벨 만나기", back = "오르벨에게 알려 주기",
				task = { kind = "kinds", need = 3, title = "서로 다른 몬스터 3종 잡기" },
				hello = "여긴 도서관이에요. 쓰러뜨린 몬스터가 전부 책에 기록되고, 한 곳을 다 채우면 사례를 드려요.",
				ask = "그런데 요즘 1층 기록이 자꾸 비어서 잠이 안 와요. 서로 다른 몬스터 셋만 잡아서 채워 주실래요?",
				thanks = "세 장이나 채워졌네요! 오늘은 푹 자겠어요. 책은 언제든 보러 오세요." },
		 },
	},
	{
		id = "f2", lv = 1, num = 2, send = true, name = "꺼져 가는 불", unlock = "신전", exp = 200, gold = 8000, item = { "hp_potion", 3 },
		steps = { 
			{ id = "temple", favor = true, npc = "Priest", title = "신전 아델린 만나기", back = "아델린에게 마석 건네기",
				task = { kind = "stone", g = 9, need = 5, title = "9등급 마석 5개 모으기" },
				hello = "여긴 신전이에요. 몬스터가 남긴 정수를 단련하고, 몸에 밴 저주를 씻어 드려요.",
				ask = "그 저주를 씻는 불이 꺼져 가요. 9등급 마석 다섯 개만 구해다 주시겠어요?",
				thanks = "불이 다시 살아났어요. 저주가 묻으면 언제든 오세요. 제가 씻어 드릴게요." },
		 },
	},
	{
		id = "f3", lv = 1, num = 3, send = true, name = "모자란 손", unlock = "현상수배소", exp = 400, gold = 15000,
		steps = { 
			{ id = "bounty", favor = true, npc = "BountyClerk", title = "현상수배소 카일 만나기", back = "카일에게 보고하기",
				task = { kind = "elite", need = 1, title = "정예(◆) 하나 쓰러뜨리기" },
				hello = "여긴 현상수배소야. 사람을 해친 놈들 얼굴이 저 벽에 붙지. 잡으면 돈을 줘.",
				ask = "요새 손이 모자라 죽겠어. 이름 앞에 ◆ 붙은 정예 하나만 처리해 줘. 센 놈이니 물약은 챙기고.",
				thanks = "깔끔하네. 자, 약속한 돈. 정예는 좋은 장비도 떨구니까 보이면 놓치지 마." },
		 },
	},
	{
		id = "f4", lv = 1, num = 4, send = true, name = "전하지 못한 장부", unlock = "잡화점 · 거래소", exp = 600, gold = 12000,
		steps = { 
			{ id = "ledger", favor = true, npc = "Merchant", title = "잡화상 하르만 만나기",
				task = { kind = "deliver", to = "Broker", need = 1, title = "거래소 페릭스에게 장부 전하기" },
				hello = "마침 잘 왔네. 물약이랑 스크롤은 여기서 팔고, 마석과 보물은 내가 사 주지.",
				ask = "그런데 가게를 비울 수가 없어서 말이야. 이 장부를 거래소의 페릭스에게 전해 주겠나?",
				thanks = "하르만의 장부군, 고맙네. 여긴 탐험가끼리 사고파는 거래소일세. 레벨 10부터 모든 마을에 팔 수 있지." },
		 },
	},
	{
		id = "f5", lv = 1, num = 5, send = true, name = "식어 버린 화로", unlock = "대장간", exp = 800, gold = 0, stone = { 9, 12 },
		steps = { 
			{ id = "ore", favor = true, npc = "Smith", title = "대장간 볼그림 만나기", back = "볼그림에게 소재 건네기",
				task = { kind = "mat", need = 3, title = "아무 소재나 3개 모으기" },
				hello = "왔냐. 무기는 쓸 만하고? 소재랑 마석만 있으면 내가 장비를 만들어 준다.",
				ask = "그 소재가 떨어져서 화로가 식었다. 가죽이든 나무든 쇠든 상관없으니 세 개만 주워 와라.",
				thanks = "이거면 불을 때겠다. 마석을 좀 챙겨 주마. 그걸로 무기를 더 두드려 봐라." },
		 },
	},
	{
		id = "f6", lv = 1, num = 6, send = true, name = "늙은 가렛의 이야기", unlock = "명예의 전당", exp = 1000, gold = 12000, item = { "hp_potion", 3 },
		steps = { 
			{ id = "tale", favor = true, npc = "HallKeeper", title = "명예의 전당 가렛 만나기", back = "가렛에게 이야기해 주기",
				task = { kind = "floor", floor = 2, need = 1, title = "던전 2층 밟고 오기" },
				hello = "저 받침대 위가 이 도시 최고들의 자리라네. 가장 강한 자, 가장 많이 잡은 자, 10층을 가장 많이 깬 자.",
				ask = "내 다리로는 이제 1층도 힘들어. 자네가 2층을 보고 와서 어떤지 이야기해 주겠나?",
				thanks = "허허, 거긴 아직 그대로구먼. 언젠가 자네 석상도 저 위에 세워 주지." },
		 },
	},
	{
		id = "m10", lv = 10, name = "첫 장비", unlock = "대장간 · 거래소",
		exp = 14000, gold = 60000, soul = 2, title = "견습 탐험가",
		steps = {
			{ id = "gear", title = "대장간에서 장비 하나 사거나 만들기", ev = "gear", target = "npc:Smith" },
			{ id = "market", title = "거래소에 물건 하나 올리기", ev = "market", target = "npc:Broker" },
			{ id = "elite", title = "정예(◆) 2마리 쓰러뜨리기", ev = "elite", need = 2, target = "gate" },
			{ id = "floor3", title = "3층 순례자의 길 밟기", auto = "floor", arg = 3, target = "gate" },
			{ id = "report", title = "교관에게 보고", report = true, target = "instructor" },
		},
	},
	{
		id = "m15", lv = 15, small = true, name = "빛나는 것", unlock = "정수",
		exp = 310, gold = 25000,
		steps = {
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
			-- 균열은 층마다 3%라 운에 막힌다 → 이 단계가 남아 있는 동안만 Rifts.QUEST_CHANCE(15%)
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
		id = "m40", lv = 40, name = "깊은 곳", unlock = "정수 강화",
		exp = 97000, gold = 600000, soul = 5, title = "심층 탐험가",
		steps = {
			{ id = "essence3", title = "정수 세 칸 채우기", auto = "essence", need = 3, target = "gate" },
			{ id = "essEnh", title = "신전에서 정수 +1", auto = "essEnh", need = 1, target = "npc:Priest" },
			{ id = "floor9", title = "9층 별무덤 밟기", auto = "floor", arg = 9, target = "gate" },
			{ id = "report", title = "교관에게 보고", report = true, target = "instructor" },
		},
	},
	{
		id = "m45", lv = 45, small = true, name = "벽에 붙은 얼굴", unlock = "약탈자 · 현상금",
		exp = 1800, gold = 250000,
		steps = {
			{ id = "bounty", title = "카일에게 하드 던전 이야기 듣기", ev = "talk", arg = "BountyClerk", target = "npc:BountyClerk",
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

-- 교관이 한 명씩 보내는 부탁들(창에서 여섯 줄을 한 번에 보여 줌)
MainQuests.SEND = {}
for _, q in MainQuests.list do
	if q.send then
		table.insert(MainQuests.SEND, q)
	end
end

-- 칭호 순서(새 칭호를 얻으면, 달고 있던 게 이 줄의 앞 칭호일 때만 바꿔 단다 — 직접 고른 다른 칭호는 그대로)
MainQuests.TITLES = { "새내기 탐험가" }

for i, q in MainQuests.list do
	q.index = i
	for _, s in q.steps do
		s.need = if s.favor then 3 else s.need or 1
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

-- 지금 보여 줄 제목 · 가야 할 곳 · 센 수(부탁은 토막마다 다름). 센 수가 없으면 nil
function MainQuests.view(step, prog)
	if not step.favor then
		local have = MainQuests.stepProg(prog, step)
		return step.title, step.target, have, step.need
	end
	local phase = MainQuests.stepProg(prog, step)
	if phase == 0 or phase >= 3 then
		return step.title, "npc:" .. step.npc, nil, nil
	elseif phase == 1 then
		local t = step.task
		if t.kind == "deliver" then
			return t.title, "npc:" .. t.to, nil, nil
		end
		return t.title, "gate", math.min(t.need, (prog and prog[step.id .. "_n"]) or 0), t.need
	end
	return step.back, "npc:" .. step.npc, nil, nil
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
