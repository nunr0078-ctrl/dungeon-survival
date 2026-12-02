-- 정수 데이터 (기획서 「정수 목록」 탭 v0.2 기준, 수치는 테스트 후 조정)
-- 흡수하면 스탯 묶음 + 패시브 1(항상 켜짐) + 액티브 1(드롭될 때 정해진 색의 액티브). 수호자(무지개)는 액티브 전부.
-- 색 수(12-02 확정): 9~7등급 1~2색, 6~4등급 2~3색, 3등급 이상 3색 이상.
-- stats 는 세부 스탯 이름(「스탯·성장」 탭)으로 적고, 아래에서 id로 바꾼다.
local Stats = require(script.Parent.Stats)

local Essences = {}

-- 등급별 스탯 예산(희귀 스탯은 1을 2.5로): 9:20 8:40 7:70 6:110 5:170 4:250 3:350 2:480 1:650, 수호자 ×1.5
Essences.BUDGET = { [9] = 20, [8] = 40, [7] = 70, [6] = 110, [5] = 170, [4] = 250, [3] = 350, [2] = 480, [1] = 650 }
Essences.GUARDIAN_MULT = 1.5

-- 드롭률(12-02 확정 초안): 일반 0.5% · 정예 3% · 균열 수호자 33%
Essences.DROP = { normal = 0.005, elite = 0.03, guardian = 0.33 }

-- 신전에서 정수 지우기 비용(마석) — 설계
Essences.REMOVE_COST = { [9] = 3, [8] = 6, [7] = 12, [6] = 25, [5] = 50, [4] = 100, [3] = 200, [2] = 400, [1] = 800 }

-- 구슬 색(액티브마다)
local C = {
	green = Color3.fromRGB(110, 220, 90),
	purple = Color3.fromRGB(170, 100, 230),
	red = Color3.fromRGB(230, 80, 70),
	gray = Color3.fromRGB(190, 180, 170),
	brown = Color3.fromRGB(170, 120, 70),
	tan = Color3.fromRGB(220, 190, 130),
	steel = Color3.fromRGB(150, 175, 220),
	blue = Color3.fromRGB(90, 150, 255),
}

-- 액티브 스킬(정수). cost: 영혼력, cd: 초. 구현은 서버 EssenceSkills.luau
Essences.actives = {
	E_Goblin_1 = { name = "독 단검", desc = "독 묻은 단검을 던져 140% + 5초 중독", cd = 8, cost = 10 }, -- 옛 정수(원작에 없음, 이미 가진 사람 호환용)
	E_Goblin_2 = { name = "덫 만들기", desc = "발밑에 덫. 10초 안에 밟은 적 2초 속박 + 120%", cd = 12, cost = 10 },
	E_Ghoul_1 = { name = "도약 할퀴기", desc = "12m 안 적에게 뛰어들어 160% + 출혈", cd = 9, cost = 12 },
	E_Ghoul_2 = { name = "포식", desc = "3초 동안 최대 체력 15% 회복", cd = 20, cost = 10 },
	E_Gnome_1 = { name = "돌 던지기", desc = "돌덩이 150% + 2초 둔화 30%", cd = 6, cost = 8 },
	E_Gnome_2 = { name = "진흙 갑옷", desc = "5초 동안 받는 피해 −25%", cd = 16, cost = 12 },
	E_BladeWolf_1 = { name = "돌진 물기", desc = "앞으로 8m 돌진, 처음 닿은 적 170%", cd = 8, cost = 10 },
	E_BladeWolf_2 = { name = "울부짖기", desc = "6초 동안 나와 주변 아군 공격력 +15%", cd = 18, cost = 12 },
	E_GoblinSword_1 = { name = "휘둘러 베기", desc = "앞쪽 6m 넓은 부채꼴 150%", cd = 7, cost = 10 },
	E_Hobgoblin_1 = { name = "내려찍기", desc = "앞쪽 땅을 내려찍어 반경 5m 200% + 1초 기절", cd = 12, cost = 18 },
	E_Hobgoblin_2 = { name = "위협의 포효", desc = "주변 7m 적 2.5초 공포", cd = 18, cost = 16 },
	E_GoblinArcher_1 = { name = "도둑 걸음", desc = "6초 은신(느려짐). 은신 중 첫 공격 치명타", cd = 16, cost = 12 },
	E_Tarunbas_1 = { name = "얼음 몽둥이", desc = "앞쪽 6m 냉기 220% + 2초 둔화 50%", cd = 10, cost = 18, element = "frost" },
	E_Tarunbas_2 = { name = "빙결 포효", desc = "주변 8m 냉기 100% + 1초 속박", cd = 14, cost = 20, element = "frost" },
}
for id, a in Essences.actives do
	a.id = id
	a.kind = "active"
	a.essence = true
end

-- fx: 패시브 효과 키 (전투 코드가 읽음)
--   trapDamage(받는 함정 피해 배수 −), bleedOnHit{chance, ratio, dur}, manastoneDrop(+확률), packHunt{atk, range},
--   lowHpAtk{below, atk}
Essences.list = {
	-- 1층 · 수정동굴 (9등급)
	-- 고블린: 패시브·액티브는 원작(영문 위키 Bestiary/Rank 9: 고블린 독 / 덫 만들기), 스탯은 원작에 없어 설계
	Goblin = {
		name = "고블린", grade = 9, monster = "Goblin",
		stats = { ["민첩"] = 8, ["시각"] = 6, ["독 내성"] = 6 },
		passive = { name = "고블린 독", desc = "공격 시 25% 확률로 3초 중독", fx = { poisonOnHit = { chance = 0.25, ratio = 0.15, dur = 3 } } },
		colors = { { name = "보라", color = C.purple, active = "E_Goblin_2" } },
	},
	Ghoul = {
		name = "구울", grade = 9, monster = "Ghoul",
		stats = { ["근력"] = 8, ["민첩"] = 8, ["고통내성"] = 4 },
		passive = { name = "썩은 손톱", desc = "공격 시 10% 확률로 출혈", fx = { bleedOnHit = { chance = 0.1, ratio = 0.2, dur = 4 } } },
		colors = { { name = "빨강", color = C.red, active = "E_Ghoul_1" }, { name = "회색", color = C.gray, active = "E_Ghoul_2" } },
	},
	Gnome = {
		name = "노움", grade = 9, monster = "Gnome",
		stats = { ["골강도"] = 8, ["대지 내성"] = 8, ["지구력"] = 4 },
		passive = { name = "광맥 감각", desc = "마석 드롭 +5%", fx = { manastoneDrop = 0.05 } },
		colors = { { name = "갈색", color = C.brown, active = "E_Gnome_1" }, { name = "황토", color = C.tan, active = "E_Gnome_2" } },
	},
	BladeWolf = {
		name = "칼날늑대", grade = 9, monster = "BladeWolf",
		stats = { ["민첩"] = 10, ["후각"] = 5, ["절삭력"] = 5 },
		passive = { name = "무리 사냥", desc = "아군 근처(25m)에서 공격력 +5%", fx = { packHunt = { atk = 0.05, range = 25 } } },
		colors = { { name = "강철", color = C.steel, active = "E_BladeWolf_1" }, { name = "빨강", color = C.red, active = "E_BladeWolf_2" } },
	},
	-- 2층 · 고블린 숲 (9등급) — 원작 수치(영문 위키 Bestiary/Rank 9).
	--   원작 스탯 중 인지 방해 +6, 집착 +7 은 우리 38종에 없는 스탯이라 뺐다.
	GoblinArcher = {
		name = "고블린 궁수", grade = 9, monster = "GoblinArcher",
		stats = { ["민첩"] = 2, ["유연성"] = 4, ["시각"] = 6, ["후각"] = 2, ["인지력"] = 2, ["명중률"] = 8, ["독 내성"] = 4 },
		passive = { name = "독화살", desc = "활 공격에 독 피해", fx = { bowPoison = { ratio = 0.2, dur = 4 } } },
		colors = { { name = "초록", color = C.green, active = "E_GoblinArcher_1" } },
	},
	-- 고블린 검사: 원작에 정수 정보 없음 → 원작 행동(시미터, 뒤로 돌아 들어와 휘둘러 벰)에 맞춰 설계
	GoblinSword = {
		name = "고블린 검사", grade = 9, monster = "GoblinSword",
		stats = { ["절삭력"] = 8, ["민첩"] = 6, ["유연성"] = 6 },
		passive = { name = "뒤치기", desc = "적의 등 뒤에서 공격하면 피해 +15%", fx = { backstab = 0.15 } },
		colors = { { name = "강철", color = C.steel, active = "E_GoblinSword_1" } },
	},
	-- 홉고블린(7등급): 원작에 생김새·패턴·정수 없음 → 고블린 무리의 큰 개체로 설계(예산 70)
	Hobgoblin = {
		name = "홉고블린", grade = 7, monster = "Hobgoblin",
		stats = { ["근력"] = 24, ["체중"] = 14, ["고통내성"] = 16, ["물리 내성"] = 6 },
		passive = { name = "위압", desc = "공격 시 10% 확률로 적 1.5초 공포", fx = { fearOnHit = { chance = 0.1, dur = 1.5 } } },
		colors = { { name = "갈색", color = C.brown, active = "E_Hobgoblin_1" }, { name = "빨강", color = C.red, active = "E_Hobgoblin_2" } },
	},
	-- 1층 균열 「빙하굴」 수호자 (5등급 ×1.5 = 255, 설계: 근력·냉기 내성 중심)
	Tarunbas = {
		name = "폭군 타룬바스", grade = 5, guardian = true, rainbow = true,
		stats = { ["근력"] = 70, ["냉기 내성"] = 60, ["체중"] = 35, ["고통내성"] = 35, ["자연 재생력"] = 12, ["골강도"] = 25 },
		passive = { name = "라이칸스로프", desc = "체력 40% 이하일 때 공격력 +20%", fx = { lowHpAtk = { below = 0.4, atk = 0.2 } } },
		colors = { { name = "무지개", color = C.blue, active = "E_Tarunbas_1" } },
		actives = { "E_Tarunbas_1", "E_Tarunbas_2" }, -- 무지개: 색에 상관없이 전부
	},
}

-- 스탯 이름 → id 로 바꿔 두기
for id, e in Essences.list do
	e.id = id
	local byId = {}
	for name, v in e.stats do
		local sid = Stats.byName[name]
		assert(sid, "정수 " .. id .. " 의 모르는 스탯: " .. name)
		byId[sid] = v
	end
	e.statIds = byId
end

-- 몬스터 id → 정수 id
Essences.byMonster = {}
for id, e in Essences.list do
	if e.monster then
		Essences.byMonster[e.monster] = id
	end
end

-- 흡수한 정수 하나(id, color)가 주는 액티브 id 목록
function Essences.activesOf(essenceId: string, color: number?): { string }
	local e = Essences.list[essenceId]
	if not e then
		return {}
	end
	if e.rainbow and e.actives then
		return e.actives
	end
	local c = e.colors[color or 1] or e.colors[1]
	return if c then { c.active } else {}
end

function Essences.getActive(activeId: string)
	return Essences.actives[activeId]
end

-- 스탯 예산 점검용(희귀 1 = 2.5)
function Essences.budgetUsed(essenceId: string): number
	local e = Essences.list[essenceId]
	local sum = 0
	for sid, v in e.statIds do
		local s = Stats.list[sid]
		sum += math.abs(v) * (if s.rare then 2.5 else 1)
	end
	return sum
end

return Essences
