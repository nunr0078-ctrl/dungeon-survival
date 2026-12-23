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
--   hello = 여기가 뭐 하는 곳인지 · ask = 부탁 · wait = 덜 하고 말 걸었을 때(%d = 지금 센 수) · wait0 = 하나도 없을 때 · give + giveBtn = 다 하고 다시 말 걸면 이 단추를 눌러 건넨다 · thanks = 고맙다는 말
--   12-23 피드백 3차 사용자 「이미 가방 안에 있어도 다시 말 걸어서 건네주기」 → 부탁받은 그 대화에서 끝나지 않는다
local MainQuests = {}

MainQuests.BIG = { 10, 20, 30, 40, 50 }

MainQuests.list = {
	{
		id = "f1", lv = 1, num = 1, send = true, name = "사서의 고민", unlock = "도서관", exp = 100, gold = 8000, item = { "hp_potion", 3 },
		steps = {
			{ id = "library", favor = true, npc = "Librarian", title = "도서관 오르벨 만나기", back = "오르벨에게 들려주기",
				task = { kind = "kinds", need = 3, title = "서로 다른 몬스터 3종 잡기" },
				hello = "…쉿. 아, 손님이네. 여긴 도서관이에요. 쓰러뜨린 몬스터가 저절로 책에 적히고, 한 곳을 다 채우면 선물도 드려요… 하암.",
				ask = "근데 1층 책이 비어서 사흘째 못 잤거든요. 빈 책이 있으면 잠이 안 와요… 서로 다른 몬스터로 셋만 잡아 와 줄래요…?",
				wait = "…아직 %d마리네요. 괜찮아요, 안 졸려요… 쿨.", wait0 = "…아직 빈 책이네요. 괜찮아요, 안 졸려요… 쿨.",
				give = "어… 책장 넘어가는 소리가 났어요. 혹시, 다 잡아 오셨어요?", giveBtn = "잡아 온 이야기를 들려준다",
				thanks = "하나, 둘, 셋… 꽉 찼다아… 이제 잘 수 있어요. 고마워요, 진짜로… 쿨…" },
		},
	},
	{
		id = "f2", lv = 1, num = 2, send = true, name = "꺼져 가는 불", unlock = "신전", exp = 200, gold = 8000, item = { "hp_potion", 3 },
		steps = {
			{ id = "temple", favor = true, npc = "Priest", title = "신전 아델린 만나기", back = "아델린에게 마석 건네기",
				task = { kind = "stone", g = 9, need = 5, title = "9등급 마석 5개 모으기" },
				hello = "어머, 손이 왜 이렇게 차요! 여긴 신전이에요. 정수를 단련하고 저주도 씻어 드리니까, 다치면 참지 말고 와요. 네?",
				ask = "불 좀 쬐라고 하고 싶은데… 저주를 씻는 불이 꺼져 가요. 9등급 마석 다섯 개만요. 다치면서 구하진 말고요, 약속해요?",
				wait = "아직 %d개네요. 천천히 해도 돼요! 저 하나도 안 급해요. …불이 조금 깜빡이긴 하는데, 정말 괜찮아요!",
				wait0 = "벌써 왔어요? 천천히 해도 돼요! 저 하나도 안 급해요. …불이 조금 깜빡이긴 하는데, 정말 괜찮아요!",
				give = "왔다! 어디 봐요, 다친 데는? 없죠? 아… 마석! 맞다, 제가 마석을 부탁했죠.", giveBtn = "마석 5개를 건넨다",
				thanks = "살아났다… 보여요? 따뜻하죠? 자, 이 물약 가져가요. 아낀다고 안 마시면 저 진짜 화낼 거예요." },
		},
	},
	{
		id = "f3", lv = 1, num = 3, send = true, name = "모자란 손", unlock = "현상수배소", exp = 400, gold = 15000,
		steps = {
			{ id = "bounty", favor = true, npc = "BountyClerk", title = "현상수배소 카일 만나기", back = "카일에게 현상금 받기",
				task = { kind = "elite", need = 1, title = "정예(◆) 하나 쓰러뜨리기" },
				hello = "야, 싸움 좀 하냐? 여긴 현상수배소. 벽에 붙은 얼굴을 잡아 오면 돈이 나와. 나머진 몰라도 돼.",
				ask = "이름 앞에 ◆ 붙은 놈 하나. 정예라고, 좀 아파. 선불 없고, 잡아 오면 바로 현찰. 물약값은 네 돈.",
				wait = "빈손이네? 외상은 안 받아. ◆ 붙은 놈, 하나.",
				give = "오, 피 냄새. 잡았구나? 잠깐, 침 좀 묻히고. 하나, 둘… 세고 있으니까 말 걸지 마.", giveBtn = "현상금을 받는다",
				thanks = "만오천, 딱 맞지? 세어 봐. …안 세? 너 마음에 든다. ◆는 장비도 떨구니까 보이면 그냥 돈이라고 생각해." },
		},
	},
	{
		id = "f4", lv = 1, num = 4, send = true, name = "전하지 못한 장부", unlock = "잡화점 · 거래소", exp = 600, gold = 12000,
		steps = {
			{ id = "ledger", favor = true, npc = "Merchant", title = "잡화상 하르만 만나기",
				task = { kind = "deliver", to = "Broker", need = 1, title = "거래소 페릭스에게 장부 전하기" },
				hello = "아이고 손님! 딱 맞춰 왔네! 물약이며 스크롤이며 없는 게 없고, 마석이랑 보물은 내가 제일 비싸게 사지!",
				ask = "근데 내 몸은 하나고 손님은 열이야, 열! 이 장부 좀 거래소 페릭스한테 갖다주게. 늦으면 그 양반, 이자를 분 단위로 매긴다니까!",
				wait = "아이고, 아직 여기 있었나! 뛰게, 뛰어! 거래소야, 거래소! 페릭스!",
				give = "용건을… 아, 하르만 씨의 장부군요. 예정보다 사흘 네 시간 늦었습니다.", giveBtn = "장부를 건넨다",
				thanks = "확인했습니다. 여기는 거래소, 탐험가끼리 사고파는 곳입니다. 규정상 레벨 10부터입니다. 9.9는 안 됩니다." },
		},
	},
	{
		id = "f5", lv = 1, num = 5, send = true, name = "식어 버린 화로", unlock = "대장간", exp = 800, gold = 0, stone = { 9, 12 },
		steps = {
			{ id = "ore", favor = true, npc = "Smith", title = "대장간 볼그림 만나기", back = "볼그림에게 소재 건네기",
				task = { kind = "mat", need = 3, title = "아무 소재나 3개 모으기" },
				hello = "…왔냐. 대장간이다. 소재랑 마석 가져오면 장비가 된다. 설명 끝.",
				ask = "화로 꺼졌다. 소재 셋. 가죽이든 나무든 쇠든. …뭘 봐. 뛰어.",
				wait = "셋이랬다. 지금 %d. …셀 줄 모르냐.", wait0 = "빈손이냐. 셋이랬다. …눈으로 주웠냐.",
				give = "…뭐냐, 그 주머니. 줘 봐.", giveBtn = "소재 3개를 건넨다",
				thanks = "흠. 타겠네. …마석 좀 가져가라. 남아서 주는 거다. 네가 고생해서가 아니고." },
		},
	},
	{
		id = "f6", lv = 1, num = 6, send = true, name = "늙은 가렛의 이야기", unlock = "명예의 전당", exp = 1000, gold = 12000, item = { "hp_potion", 3 },
		steps = {
			{ id = "tale", favor = true, npc = "HallKeeper", title = "명예의 전당 가렛 만나기", back = "가렛에게 이야기해 주기",
				task = { kind = "floor", floor = 2, need = 1, title = "던전 2층 밟고 오기" },
				hello = "오, 젊은이! 저 받침대가 이 도시 일등들 자리라네. 제일 센 놈, 제일 많이 잡은 놈, 10층을 제일 많이 깬 놈. …나? 나는 제일 잘생긴 놈이었지.",
				ask = "내가 자네만 할 땐 2층을 맨발로… 아니, 3층이었나? 하여간 무릎이 이래서 못 가. 2층 좀 보고 와서 얘기해 주게.",
				wait = "벌써 왔나? 2층은? 안 갔어? 그럼 내 얘기를 먼저… 아, 간다고. 그래, 그래.",
				give = "왔구먼, 왔어! 앉게, 앉아. 그래서 2층은 어떻던가? 아직도 그 냄새가 나던가?", giveBtn = "2층 이야기를 들려준다",
				thanks = "허허허! 거긴 하나도 안 변했구먼. 고맙네, 오늘은 내가 스무 살이었어. 자네 석상 자리, 내가 하나 맡아 둠세." },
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
				say = "하드 던전? 거긴 몬스터보다 사람이 비싸. 먼저 치면 약탈자, 얼굴이 여기 붙고 값이 매겨지지. 네 얼굴은 얼마쯤 하려나?" },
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
