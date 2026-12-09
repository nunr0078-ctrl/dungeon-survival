-- 종족 고유 강화 (12-10, 기획서 「스탯·성장」 탭 「종족 고유 강화」 표 기준)
--   · 다섯 종족 모두. 마을의 종족별 NPC에게 1~5단계는 골드(50만 · 100만 · 200만 · 400만 · 800만 G), 6단계는 균열석·희귀 보물.
--   · 영구 스탯이라 회귀해도 남는다(d.stats.raceEnh = 지금 단계까지의 스탯 합, d.raceEnh = 단계·고른 것).
--   · 바바리안 「혼령 각인」만 원작, 나머지는 원작 설정(인간 오러 · 수인 영혼수 · 요정 정령술 · 드워프 룬) 바탕 설계.
--   · 표에서 「소폭·대폭」으로만 적힌 수치와 3·6단계 능력의 숫자는 설계(밸런스 때 다시 잡음).
--   · 종족을 바꾸면(종족 변경권) 단계는 새 종족 강화에 그대로 옮기고, 고른 것(속성·영혼수·룬)은 다시 고른다(설계).
local RaceEnh = {}

RaceEnh.MAX = 6
RaceEnh.COST = { 500000, 1000000, 2000000, 4000000, 8000000 } -- 1~5단계 골드
RaceEnh.STAGE6 = { riftStone = 20, treasure = 3, sand = 2 } -- 6단계: 균열석 20 + 종족 재료 보물 3 + 황금 모래 2(12-10 사용자: 더 무겁게)
RaceEnh.SAND = "GoldenSand" -- 황금 모래(9층 원시 정령의 땅): 종족 강화 6단계 공통 재료
RaceEnh.NPC_RANGE = 16 -- 이 거리 안에서만 새길 수 있다

-- 요정 「정령 계약」에서 고르는 속성(감응도 + 정령)
RaceEnh.ELEMENTS = { "fire", "frost", "lightning", "earth", "wind", "water" }
RaceEnh.ELEMENT_NAMES = { fire = "화염", frost = "냉기", lightning = "번개", earth = "대지", wind = "바람", water = "물" }

-- 수인 「영혼수」: 함께 싸우는 짐승(던전 안에서만). dmg = 내 공격력 비율, every = 공격 간격(초)
RaceEnh.BEASTS = {
	wolf = { name = "늑대", desc = "빠르게 달라붙어 문다", dmg = 0.45, every = 1.0, speed = 24, range = 4, color = Color3.fromRGB(150, 190, 255),
		merge = { atk = 0.25 }, mergeDesc = "공격력 +25%" },
	bear = { name = "곰", desc = "느리지만 한 방이 무겁다", dmg = 0.8, every = 1.8, speed = 17, range = 5, color = Color3.fromRGB(190, 160, 255),
		merge = { dr = 0.3 }, mergeDesc = "받는 피해 −30%" },
	hawk = { name = "매", desc = "멀리서 내리꽂는다", dmg = 0.4, every = 1.1, speed = 30, range = 30, ranged = true, color = Color3.fromRGB(140, 230, 230),
		merge = { atk = 0.15, dr = 0.1 }, mergeDesc = "공격력 +15% · 받는 피해 −10%" },
}
RaceEnh.BEAST_ORDER = { "wolf", "bear", "hawk" }
RaceEnh.BEAST_BOOST = 1.5 -- 4단계 「영혼수 강화」: 영혼수 피해 ×1.5

-- 요정 「하급 정령」(3단계) · 「상급 정령」(6단계): 내 곁에 떠서 가까운 적에게 그 속성 화살
RaceEnh.SPIRIT = { dmg = 0.4, every = 1.5, range = 32, greaterMult = 2, splash = 6 }

-- 드워프 「장비 룬」: 착용한 장비 하나에 새긴다(3단계 1개 · 6단계 2개). 그 장비를 끼고 있을 때만
RaceEnh.RUNES = {
	guard = { name = "수호의 룬", desc = "방어력 +10%", def = 0.10 },
	might = { name = "힘의 룬", desc = "공격력 +8%", atk = 0.08 },
	life = { name = "생명의 룬", desc = "최대 체력 +8%", hp = 0.08 },
}
RaceEnh.RUNE_ORDER = { "guard", "might", "life" }

-- 종족 액티브(스킬 바에 넣어 씀). id는 RC_ 로 시작
RaceEnh.actives = {
	RC_WildBurst = {
		id = "RC_WildBurst", name = "야성분출", kind = "active", raceActive = true, race = "Barbarian", stage = 3, cd = 45, cost = 20,
		desc = "포효해 주변 적의 시선을 끈다. 12초 동안 나를 노리는 적 하나당 공격력 +5%·받는 피해 −3%(최대 8마리)",
		iconColor = Color3.fromRGB(200, 60, 60),
	},
	RC_SoulMerge = {
		id = "RC_SoulMerge", name = "영혼수 합체", kind = "active", raceActive = true, race = "Beastkin", stage = 6, cd = 90, cost = 30,
		desc = "영혼수와 하나가 된다. 15초 동안 영혼수의 힘(늑대: 공격력 +25% · 곰: 받는 피해 −30% · 매: 공격력 +15%·받는 피해 −10%)",
		iconColor = Color3.fromRGB(230, 160, 60),
	},
}
RaceEnh.WILD = { radius = 25, max = 8, atk = 0.05, dr = 0.03, dur = 12 }
RaceEnh.MERGE_DUR = 15

-- 단계표. stats = 그 단계에서 오르는 세부 스탯, el = 요정이 고른 속성 감응도(+값), fx = 능력
RaceEnh.list = {
	Human = {
		name = "오러 수련", verb = "수련한다", act = "수련하기", treasure = "SealedMalice",
		stages = {
			{ name = "근력 단련", desc = "근력 +20", stats = { str = 20 } },
			{ name = "정신 수양", desc = "인지력 +20 · 정신력 +20", stats = { perception = 20, mental = 20 } },
			{ name = "오러", desc = "무기에 오러가 맺힌다. 물리 공격이 적 방어력의 10%를 무시", fx = { armorPen = 0.10 }, core = true },
			{ name = "검의 길", desc = "절삭력 +30", stats = { cutting = 30 } },
			{ name = "백전의 몸", desc = "적응력 +40", stats = { adapt = 40 } },
			{ name = "오러 강화", desc = "오러가 짙어진다. 방어력 무시 10% → 25%", fx = { armorPen = 0.25 }, core = true },
		},
	},
	Barbarian = {
		name = "혼령 각인", verb = "새긴다", act = "새기기", treasure = "CooledLavaHeart",
		stages = {
			{ name = "선조의 피", desc = "자연 재생력 +10", stats = { regen = 10 } },
			{ name = "강철 거죽", desc = "지구력 +20 · 항마력 +10", stats = { endurance = 20, magicRes = 10 } },
			{ name = "야성의 혼", desc = "내가 때린 적은 나를 노린다. 액티브 「야성분출」을 쓸 수 있다", fx = { taunt = 0.5 }, core = true, active = "RC_WildBurst" },
			{ name = "전사의 혼", desc = "정신력 +20 · 영혼력 +10", stats = { mental = 20, soul = 10 } },
			{ name = "거인의 숨", desc = "기력 +50", stats = { vigor = 50 } },
			{ name = "무구의 혼", desc = "무구에 혼이 깃든다. 장비의 기본 능력치(공격·방어·체력) +20%", fx = { gear = 0.20 }, core = true },
		},
	},
	Beastkin = {
		name = "영혼수 계약", verb = "계약한다", act = "계약하기", treasure = "OriginalSin",
		stages = {
			{ name = "야생의 감각", desc = "후각 +20 · 청각 +20", stats = { smell = 20, hearing = 20 } },
			{ name = "사냥꾼의 다리", desc = "민첩성 +30", stats = { agi = 30 } },
			{ name = "영혼수", desc = "늑대·곰·매 중 하나와 계약한다. 던전에서 곁에 나타나 함께 싸운다", fx = { beast = true }, core = true, choose = "beast" },
			{ name = "영혼수 강화", desc = "영혼수 피해 ×1.5", fx = { beastBoost = true } },
			{ name = "피 끓는 사냥", desc = "투쟁심 +40", stats = { fight = 40 } },
			{ name = "영혼수 합체", desc = "액티브 「영혼수 합체」: 15초 동안 영혼수와 하나가 된다", core = true, active = "RC_SoulMerge" },
		},
	},
	Fairy = {
		name = "정령 계약", verb = "계약한다", act = "계약하기", treasure = "SealedMalice",
		stages = {
			{ name = "정령의 속삭임", desc = "속성 하나를 고른다. 그 속성 감응도 +5", el = 5, choose = "el" },
			{ name = "영혼의 샘", desc = "영혼력 +20", stats = { soul = 20 } },
			{ name = "하급 정령", desc = "고른 속성의 하급 정령이 던전에서 곁에 떠서 가까운 적을 쏜다", fx = { spirit = 1 }, core = true },
			{ name = "정령 공명", desc = "고른 속성 감응도 +10", el = 10 },
			{ name = "맑은 영혼", desc = "영혼 재생력 +5", stats = { soulRegen = 5 } },
			{ name = "상급 정령", desc = "정령이 상급으로 자란다. 피해 ×2, 맞은 자리 둘레에도 피해", fx = { spirit = 2 }, core = true },
		},
	},
	Dwarf = {
		name = "룬 각인", verb = "새긴다", act = "새기기", treasure = "EarthShard",
		stages = {
			{ name = "단단한 뼈", desc = "골강도 +30", stats = { bone = 30 } },
			{ name = "광부의 숨", desc = "지구력 +30", stats = { endurance = 30 } },
			{ name = "장비 룬", desc = "착용한 장비 하나에 룬을 새긴다(수호: 방어력 +10% · 힘: 공격력 +8% · 생명: 최대 체력 +8%)", fx = { runes = 1 }, core = true },
			{ name = "바위 피부", desc = "물리 내성 +10", stats = { physRes = 10 } },
			{ name = "대지의 무게", desc = "체중 +30 · 고통내성 +30", stats = { weight = 30, pain = 30 } },
			{ name = "룬 두 개", desc = "룬을 하나 더 새길 수 있다(장비 두 개)", fx = { runes = 2 }, core = true },
		},
	},
}

function RaceEnh.of(race: string?)
	return race and RaceEnh.list[race] or nil
end

function RaceEnh.stageOf(d): number
	return (d and d.raceEnh and d.raceEnh.stage) or 0
end

-- 지금 단계까지의 세부 스탯 합(요정 감응도는 고른 속성으로)
function RaceEnh.statsFor(race: string, stage: number, el: string?)
	local out = {}
	local def = RaceEnh.list[race]
	if not def then
		return out
	end
	for i = 1, math.min(stage, RaceEnh.MAX) do
		local s = def.stages[i]
		for id, v in s.stats or {} do
			out[id] = (out[id] or 0) + v
		end
		if s.el and el then
			local id = "sense_" .. el
			out[id] = (out[id] or 0) + s.el
		end
	end
	return out
end

-- 저장 데이터의 종족 강화 스탯을 다시 계산(단계·종족·고른 속성이 바뀐 뒤)
function RaceEnh.recompute(d)
	d.raceEnh = d.raceEnh or { stage = 0, runes = {} }
	d.stats = d.stats or {}
	d.stats.raceEnh = RaceEnh.statsFor(d.race or "", RaceEnh.stageOf(d), d.raceEnh.el)
end

-- 지금 켜진 능력 모음: armorPen · taunt · gear · beast(true) · beastBoost · spirit(1|2) · runes(개수)
function RaceEnh.fx(d)
	local out = {}
	local def = d and RaceEnh.list[d.race or ""]
	if not def then
		return out
	end
	for i = 1, math.min(RaceEnh.stageOf(d), RaceEnh.MAX) do
		for k, v in def.stages[i].fx or {} do
			out[k] = v -- 뒤 단계가 앞 단계를 덮는다(오러 10% → 25%, 룬 1 → 2, 정령 1 → 2)
		end
	end
	return out
end

-- 이 종족 액티브를 쓸 수 있나
function RaceEnh.ownsActive(d, id: string): boolean
	local a = RaceEnh.actives[id]
	if not a or not d or d.race ~= a.race then
		return false
	end
	return RaceEnh.stageOf(d) >= a.stage
end

function RaceEnh.getActive(id: string)
	return RaceEnh.actives[id]
end

-- 다음 단계에 드는 것: { gold = n } 또는 { riftStone, treasure(id), treasureN, sand }
function RaceEnh.costOf(race: string, nextStage: number)
	if nextStage <= 5 then
		return { gold = RaceEnh.COST[nextStage] }
	end
	local def = RaceEnh.list[race]
	return {
		riftStone = RaceEnh.STAGE6.riftStone,
		treasure = def and def.treasure, treasureN = RaceEnh.STAGE6.treasure,
		sand = RaceEnh.STAGE6.sand,
	}
end

return RaceEnh
