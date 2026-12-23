-- 장비 데이터 (5단계, 12-04 확정 규칙)
--   등급 = 원작 소재 단계 1~6(강철 → 라이티늄 → 아이디움 → 월광석 → 미스릴 → 미스티움). 넘버스는 그 위에 따로
--   부위 8: 무기·방패·투구·갑옷·장갑·하의·신발·반지 / 무기 6종(직업별로 쓸 수 있는 것이 정해짐)
--   방어구는 중갑(금속)·경갑(가죽)으로 나뉜다. 중갑 = 방어↑ 이동↓, 경갑 = 방어 중간·회피·이동↑
--   능력치 = 기본(공격력·방어력·체력) + 세부 스탯 옵션 0~3개(무작위, 높은 단계일수록 많이)
--   강화: 일반 +15 / 넘버스 +8~+10(더 어렵고 1강 폭이 큼). 승계: −2강, 어느 부위로든, 넘버스는 없음
-- 수치는 1차 값이다. 종족 강화·강화 +15까지 다 들어간 뒤 최종 밸런스에서 다시 맞춘다(로드맵 10단계)
local Equipment = {}

---------------------------------------------------------------- 소재 단계
-- metal: 원작 금속 / leather: 경갑 가죽 / wood: 활·지팡이 재료
-- 원작에 단계가 나온 것: 강철1 · 라이티늄2 · 와이번 가죽2 · 아이디움3 · 트롤 뼈3 · 월광석4 · 보르탈 나무4 · 미스릴5 · 오우거 가죽5 · 미스티움6
-- 원작에 없어 채운 것(설계): 1단계 가죽·나무, 3·4·6단계 가죽, 2·5·6단계 나무
Equipment.TIERS = {
	{ metal = "강철", leather = "칼날늑대 가죽", wood = "물푸레나무", color = Color3.fromRGB(170, 170, 176) },
	{ metal = "라이티늄", leather = "와이번 가죽", wood = "레드우드", color = Color3.fromRGB(236, 236, 240) },
	{ metal = "아이디움", leather = "트롤 가죽", wood = "트롤 뼈", color = Color3.fromRGB(120, 190, 150) },
	{ metal = "월광석", leather = "기가울프 가죽", wood = "보르탈 나무", color = Color3.fromRGB(150, 170, 240) },
	{ metal = "미스릴", leather = "오우거 가죽", wood = "미스릴", color = Color3.fromRGB(190, 140, 240) },
	{ metal = "미스티움", leather = "드레이크 가죽", wood = "세계수", color = Color3.fromRGB(240, 180, 90) },
}
Equipment.NUMBERS_COLOR = Color3.fromRGB(240, 110, 90)

-- 층 → 나오는 소재 단계(4층 탐험가쯤 돼야 2단계 — 원작 감각)
Equipment.FLOOR_TIER = { 1, 1, 1, 2, 2, 3, 3, 4, 5, 5 }

---------------------------------------------------------------- 부위·무기
Equipment.SLOTS = { "weapon", "shield", "helm", "armor", "gloves", "legs", "boots", "ring" } -- weapon·shield 는 12-16부터 오른손·왼손 칸(둘 다 무기·방패를 넣을 수 있음, 아래 「양손 자유 장착」)
Equipment.SLOT_NAMES = {
	weapon = "무기", shield = "방패", helm = "투구", armor = "갑옷", gloves = "장갑", legs = "하의", boots = "신발", ring = "반지",
}

-- 무기 6종. atk: 단계 기본 공격력 배수, speed: 공격 간격 배수(작을수록 빠름)
Equipment.WEAPONS = {
	-- speed = 평타 간격 배수(직업 간격 Combat.ATTACK_INTERVAL 에 곱함) · swing = 평타 한 방 피해 배수
	--   12-23 사용자 「무기마다 공격 속도가 다르면 — 단검 빠르고 창도 빠른 편, 검은 묵직하고 마법도 살짝 느리게」: 간격을 바꾼 만큼 한 방(swing)을 같이 바꿔 1초당 피해는 예전 그대로
	--   전사 장검 0.45→0.52 · 철퇴 0.52→0.65 · 창 0.47→0.38 · 도적 단검 0.27→0.26 · 마법사 0.42→0.52 · 활 그대로(꾹 누르면 차징)
	sword = { name = "장검", mat = "metal", atk = 1.0, speed = 1.15, swing = 1.15, style = "앞쪽을 고르게 벤다" },
	mace = { name = "철퇴", mat = "metal", atk = 1.15, speed = 1.45, swing = 1.26, style = "느리지만 넓게 휩쓸어 밀쳐 내고, 마무리 일격은 땅을 울린다" }, -- 무겁고 느림
	spear = { name = "창", mat = "metal", atk = 1.05, speed = 0.85, swing = 0.81, reach = 1.3, style = "길고 빠르게 휩쓸고, 마무리 일격은 멀리 찔러 한 줄의 적을 꿰뚫는다" }, -- 원작 비중이 커서 추가(12-04)
	dagger = { name = "단검", mat = "metal", atk = 0.8, speed = 0.81, swing = 0.95, style = "빠르게 찌르고, 등 뒤를 노리면 더 아프다" },
	bow = { name = "장궁", mat = "wood", atk = 1.0, speed = 1.0 },
	staff = { name = "지팡이", mat = "wood", atk = 1.0, speed = 1.24, swing = 1.24 },
}
-- 직업별로 들 수 있는 무기·방패(12-04 확정: 기본 공격이 직업별이라 두 번 일하지 않게)
Equipment.JOB_WEAPONS = {
	Warrior = { sword = true, mace = true, spear = true },
	Rogue = { dagger = true, sword = true },
	Archer = { bow = true },
	Mage = { staff = true },
}
Equipment.JOB_SHIELD = { Warrior = true, Rogue = true, Mage = true } -- 12-18 저녁 사용자 「방패는 마법사도 들 만하지 않나」

-- 12-16 양손 자유 장착(사용자 「방패도 주무기에, 장검 두 개도, 자유롭게 — 오른손이 주손, 하나만 들면 두 손으로, 둘이면 양손에」)
--   저장 칸 이름은 그대로 쓴다: "weapon" = 오른손 · "shield" = 왼손. 두 칸 모두 무기·방패를 넣을 수 있다(직업별 무기 제한은 그대로 — 사용자 확인)
--   드는 방식(grip): solo 근접 무기 한 자루(한 손으로 침, 12-16 두 손 동작은 뺌) · 1h 활·지팡이 · ws 무기+방패 · dual 쌍수 · s1 방패 하나 · s2 방패 둘 · none
--   역할(사용자 확인 「역할이 갈리게」): 한 자루(근접 무기 하나, 왼손 빔) = 무기 공격력 ×SOLO · 쌍수 = 왼손 무기 공격력 ×DUAL_OFF 를 더하고 공격 간격 ×DUAL_SPEED · 방패 = 막기·방어
--     방패로 치기 = 같은 단계 무기 공격력 ×SHIELD_ATK(둘째 방패는 ×SHIELD_SECOND 더, 방어력도 ×SHIELD_SECOND)
Equipment.HAND_NAMES = { weapon = "오른손", shield = "왼손" }
Equipment.ONE_HAND = { sword = true, mace = true, dagger = true } -- 왼손에도 들 수 있는 무기(창·활·지팡이는 오른손만 · 창·지팡이는 왼손에 방패 가능)
Equipment.NO_OFFHAND = { bow = true } -- 왼손을 비워야 하는 무기
Equipment.SHIELD_ONLY_OFFHAND = { staff = true, spear = true } -- 왼손엔 방패만(12-18 저녁: 지팡이 + 방패 허용)
-- 12-16 드는 방식별 성능(사용자 「역할이 갈리게」, 수치는 Claude 가 정해 보고): 3단계 장검(공격 36) 기준
--   한 자루 = 한 방 48.6(×1.35) + 맞은 적이 조금 밀림(12-16 모션은 한 손으로 바꿈, 수치는 유지) · 쌍수 = 한 방 43.2(오른손 + 왼손의 20%)에 간격 ×0.85(초당 피해는 두 손보다 4%쯤 위, 대신 무기 두 자루 값)
--   무기 + 방패 = 한 방 36 + 방패 방어 · 방패만 = 공격은 무기의 45%, 밀쳐 냄 · 방패 둘 = 둘째 방패의 공격·방어 40%가 더해짐
Equipment.GRIP = { SOLO = 1.35, DUAL_OFF = 0.2, DUAL_SPEED = 0.85, SHIELD_ATK = 0.45, SHIELD_SECOND = 0.4 }
-- 12-18 저녁 마법사 드는 방식별 최종 피해(평타·스킬 모두): 지팡이만(1h) = 마법 +15% · 지팡이 + 방패(ws) = 그대로 + 방패 방어·막기 ·
--   방패만(s1·s2) = 지팡이가 없어 마력탄 공격력이 방패 값(무기의 45%)이라 따로 깎지 않음
Equipment.MAGE_GRIP = { ["1h"] = 1.15, ws = 1.0 }
Equipment.SHIELD_WEAPON = { name = "방패", speed = 1.05, reach = 0.8 } -- 방패로 칠 때의 무기 성질
Equipment.GRIP_NAMES = { solo = "한 자루", ["1h"] = "한 손", ws = "무기 + 방패", dual = "쌍수", s1 = "방패", s2 = "방패 둘" }
-- 장비 창에 보여 줄 한 줄 설명(수치는 Equipment.GRIP 에서)
function Equipment.gripDesc(grip: string?, kind: string?): string?
	local G = Equipment.GRIP
	if grip == "solo" then
		return string.format("무기 한 자루 · 무기 공격력 +%d%% · 맞은 적이 밀려남", math.floor((G.SOLO - 1) * 100 + 0.5))
	elseif grip == "dual" then
		return string.format("쌍수 · 왼손 무기 공격력의 %d%% 더함 · 공격 간격 −%d%%", math.floor(G.DUAL_OFF * 100 + 0.5), math.floor((1 - G.DUAL_SPEED) * 100 + 0.5))
	elseif grip == "ws" then
		return if kind == "staff" then "지팡이 + 방패 · 방패 방어력과 막기(마법 피해 보너스 없음)" else "무기 + 방패 · 방패 방어력과 막기"
	elseif grip == "1h" and kind == "staff" then
		return string.format("지팡이만 · 마법 피해 +%d%%(마법사)", math.floor((Equipment.MAGE_GRIP["1h"] - 1) * 100 + 0.5))
	elseif grip == "s1" then
		return string.format("방패로 침 · 공격력은 무기의 %d%% · 적을 밀쳐 냄", math.floor(G.SHIELD_ATK * 100 + 0.5))
	elseif grip == "s2" then
		return string.format("방패 둘 · 둘째 방패의 공격·방어 %d%% 더함 · 적을 밀쳐 냄", math.floor(G.SHIELD_SECOND * 100 + 0.5))
	end
	return nil
end

-- 이 직업이 이 장비를 손에 들 수 있나
function Equipment.jobCanHold(job: string?, it): boolean
	if not it then
		return false
	elseif it.slot == "weapon" then
		return (Equipment.JOB_WEAPONS[job or ""] or {})[it.kind] == true
	elseif it.slot == "shield" then
		return Equipment.JOB_SHIELD[job or ""] == true
	end
	return false
end

-- 손 칸(hand = "weapon" 오른손 | "shield" 왼손)에 이 장비를 넣을 수 있나
function Equipment.canHold(job: string?, hand: string, it): boolean
	if not Equipment.jobCanHold(job, it) then
		return false
	end
	if hand == "shield" and it.slot == "weapon" then
		return Equipment.ONE_HAND[it.kind] == true
	end
	return hand == "weapon" or hand == "shield"
end

-- 두 손에 든 것을 규칙에 맞게 정리한다. prefer = 방금 넣은 칸(부딪히면 그쪽을 남김). 돌려줌: 오른손, 왼손, 드는 방식
--   · 방패 하나만 = 왼팔 · 무기 하나만 = 오른손 · 오른손 방패 + 왼손 무기 = 서로 바꿈 · 창 = 왼손엔 방패만 · 활·지팡이 = 왼손 비움
function Equipment.hands(job: string?, right, left, prefer: string?)
	if right and not Equipment.jobCanHold(job, right) then
		right = nil
	end
	if left and not Equipment.jobCanHold(job, left) then
		left = nil
	end
	if right and left and right.uid == left.uid then
		if prefer == "shield" then
			right = nil
		else
			left = nil
		end
	end
	if right and left then
		local rw, lw = right.slot == "weapon", left.slot == "weapon"
		if rw and Equipment.NO_OFFHAND[right.kind] then -- 활(12-18 저녁: 지팡이는 왼손 방패 허용)
			if prefer == "shield" then
				right = nil
			else
				left = nil
			end
		elseif rw and lw and not (Equipment.ONE_HAND[left.kind] and not Equipment.SHIELD_ONLY_OFFHAND[right.kind]) then -- 창·지팡이 + 왼손 무기는 안 됨(방패는 됨)
			if prefer == "shield" and Equipment.ONE_HAND[left.kind] then
				right = nil
			else
				left = nil
			end
		elseif lw and not Equipment.ONE_HAND[left.kind] then
			left = nil
		end
	end
	if right and left and right.slot == "shield" and left.slot == "weapon" then
		right, left = left, right -- 무기는 오른손
	end
	if left and not right and left.slot == "weapon" then
		right, left = left, nil -- 무기 하나 = 오른손
	end
	if right and not left and right.slot == "shield" then
		right, left = nil, right -- 방패 하나 = 왼팔
	end
	local grip = "none"
	if right and right.slot == "weapon" then
		if not left then
			grip = if Equipment.NO_OFFHAND[right.kind] or right.kind == "staff" then "1h" else "solo" -- 12-16 사용자: 무기 하나면 한 손으로 친다(두 손 동작 뺌), 한 자루 보너스는 유지 · 활·지팡이는 그대로
		else
			grip = if left.slot == "shield" then "ws" else "dual"
		end
	elseif left then
		grip = if right then "s2" else "s1"
	end
	return right, left, grip
end

-- 방어구 이름(중갑·경갑)
Equipment.ARMOR_NAMES = {
	heavy = { helm = "투구", armor = "흉갑", gloves = "건틀릿", legs = "각반", boots = "철장화" },
	light = { helm = "두건", armor = "갑옷", gloves = "장갑", legs = "바지", boots = "장화" }, -- 소재 이름에 「가죽」이 들어가 있다(와이번 가죽 갑옷 — 원작)
}

---------------------------------------------------------------- 기본 능력치(단계별, 강화 0)
Equipment.BASE = {
	weaponAtk = { 8, 18, 36, 65, 110, 180 },
	shieldDef = { 5, 11, 22, 40, 68, 108 },
	armorDef = { 3, 7, 14, 26, 44, 70 }, -- 중갑 한 부위(투구·흉갑·장갑·하의·신발)
	chestHp = { 15, 35, 70, 130, 220, 350 }, -- 흉갑(갑옷 부위)만 체력도 준다
}
Equipment.LIGHT_DEF = 0.6 -- 경갑 방어 배수
Equipment.LIGHT_HP = 0.7 -- 경갑 갑옷 체력 배수
Equipment.HEAVY_MOVE = -0.015 -- 중갑 한 부위당 이동 속도
Equipment.LIGHT_DODGE = 0.006 -- 경갑 한 부위당 회피 확률
Equipment.LIGHT_MOVE = 0.01 -- 경갑 한 부위당 이동 속도
Equipment.SHIELD_BLOCK = 0.25 -- 방패를 들면 정면 피해 감소(막기 스킬과 별개)

---------------------------------------------------------------- 무게 (12-04 확정: 넘치면 넘친 만큼 느려지고, 많이 넘치면 거의 못 움직인다)
-- 가방 무게 = 가진 장비(착용 포함) + 소재·보물·소모품. 들 수 있는 무게 = 기본 + 근력 × 배수
Equipment.WEIGHT = {
	weapon = { sword = 6, mace = 9, spear = 7, dagger = 2, bow = 3, staff = 3 },
	shield = 8, ring = 0.2,
	heavy = { helm = 4, armor = 10, gloves = 3, legs = 6, boots = 4 }, -- 중갑
	light = { helm = 2, armor = 5, gloves = 1.5, legs = 3, boots = 2 }, -- 경갑
}
Equipment.WEIGHT_MATERIAL = 0.5 -- 소재 1개
Equipment.WEIGHT_ITEM = 0.2 -- 보물·소모품 1개
Equipment.CARRY_BASE = 60 -- 12-04: 40 → 60, 근력 1당 1.5 → 2.5 (근력 15 캐릭터가 장비 한 벌·소재만 들어도 거의 못 움직이던 문제)
Equipment.CARRY_PER_STR = 2.5
-- 넘친 비율(넘친 무게 / 들 수 있는 무게)만큼 이동 속도가 줄어든다: 1 − 넘친 비율 × 1.5, 가장 느려도 8%
-- 예) 10% 넘침 → 85%, 30% → 55%, 50% → 25%, 62% 넘으면 8%(거의 못 움직임)
Equipment.OVERWEIGHT_SLOPE = 1.5
Equipment.OVERWEIGHT_MIN = 0.08

function Equipment.weightOf(item): number
	local W = Equipment.WEIGHT
	if item.slot == "weapon" then
		return W.weapon[item.kind or "sword"] or 5
	elseif item.slot == "shield" then
		return W.shield
	elseif item.slot == "ring" then
		return W.ring
	end
	return (if item.heavy then W.heavy else W.light)[item.slot] or 2
end

-- d(저장 데이터) 전체 무게
function Equipment.carried(d): number
	local w = 0
	for _, it in d.equipment or {} do
		w += Equipment.weightOf(it)
	end
	for id, c in d.items or {} do
		w += c * (if string.sub(id, 1, 4) == "mat_" then Equipment.WEIGHT_MATERIAL else Equipment.WEIGHT_ITEM)
	end
	return w
end

function Equipment.capacity(str: number): number
	return Equipment.CARRY_BASE + math.max(0, str) * Equipment.CARRY_PER_STR
end

function Equipment.weightSpeed(weight: number, cap: number): number
	if weight <= cap then
		return 1
	end
	return math.max(Equipment.OVERWEIGHT_MIN, 1 - (weight - cap) / cap * Equipment.OVERWEIGHT_SLOPE)
end

---------------------------------------------------------------- 세부 스탯 옵션(무작위)
-- 단계별 옵션 개수(min, max). 반지는 +1
Equipment.OPTION_COUNT = { { 0, 1 }, { 0, 1 }, { 1, 2 }, { 1, 2 }, { 2, 3 }, { 2, 3 } }
Equipment.OPTION_SCALE = { 1, 1.8, 3, 4.5, 6.5, 9 } -- 단계별 옵션 크기 배수
Equipment.OPTION_BASE = { 2, 4 } -- 일반 스탯 기준 범위(× 단계 배수)
Equipment.OPTION_RARE = 0.4 -- 희귀 스탯(물리 내성·항마력·감응도 등)은 이만큼
Equipment.OPTION_SUPER_MIN_TIER = 5 -- 초희귀(근질량·영혼 재생력·수복력)는 5단계부터, 아주 작게
Equipment.OPTION_SUPER = 0.15
Equipment.OPTION_EXCLUDE = { appetite = true, boneDensity = true } -- 효과 없는 스탯은 안 붙음
-- 부위별로 잘 붙는 스탯(가중치 3배). 나머지 스탯도 낮은 확률로 붙는다
Equipment.OPTION_BIAS = {
	weapon = { "str", "agi", "cutting", "accuracy", "luck", "mana", "fight" },
	shield = { "bone", "physRes", "weight", "pain", "magicRes" },
	helm = { "mental", "sight", "hearing", "sixth", "magicRes" },
	armor = { "bone", "physRes", "regen", "vigor", "resAll" },
	gloves = { "str", "cutting", "accuracy", "flex" },
	legs = { "endurance", "weight", "pain", "bone" },
	boots = { "agi", "jump", "flex", "endurance" },
	ring = { "soul", "luck", "senseAll", "mana", "resAll", "magicRes" },
}

---------------------------------------------------------------- 강화
-- 일반: +15. 기획서 강화 표(성공 %, 실패 시 하락, 파괴 %)
Equipment.ENHANCE = { -- 12-04 재조정(B안): +10부터 실패하면 −1강 + 파괴
	{ 100, 0, 0 }, { 95, 0, 0 }, { 90, 0, 0 }, { 85, 0, 0 }, { 80, 0, 0 }, -- +0→1 ~ +4→5
	{ 60, 0, 0 }, { 55, 0, 0 }, { 50, 0, 0 }, { 45, 0, 0 }, { 40, 0, 0 }, -- +5→6 ~ +9→10 (실패해도 유지)
	{ 35, 1, 2 }, { 30, 1, 4 }, { 25, 1, 6 }, { 20, 1, 8 }, { 15, 1, 10 }, -- +10→11 ~ +14→15
}
-- 넘버스(12-04 재조정, 극악): 상한 +10(세·네 자리) / +8(한·두 자리). +1부터 하락, +2부터 파괴 — 파괴되면 그 넘버스는 사라진다
--   강화 확률 상승권·파괴 방지권(8단계 과금)이 의미 있게
Equipment.ENHANCE_NUMBERS = {
	{ 50, 0, 0 }, { 40, 1, 0 },
	{ 35, 1, 2 }, { 30, 1, 3 }, { 25, 1, 5 }, { 20, 1, 7 },
	{ 15, 1, 10 }, { 12, 1, 12 }, { 8, 1, 15 }, { 5, 1, 20 },
}
Equipment.NUMBERS_CAP_HIGH = 10 -- 100번 이상
Equipment.NUMBERS_CAP_LOW = 8 -- 99번 이하
-- 1강당 기본 능력치 상승(옵션은 그대로)
Equipment.PER_LEVEL = 0.05
Equipment.PER_LEVEL_HIGH = 0.08 -- +10 넘는 단계부터(일반)
Equipment.PER_LEVEL_NUMBERS = 0.12

-- 강화 1회 마석 비용(개수) = ENHANCE_STONES[만들 강화 수](12-23). 넘버스는 18 × (현재 강화 + 1)^1.4
-- 12-05: 마석 등급제 — 단계에 맞는 등급 마석(Config/Manastones.TIER_GRADE: 9·8·7·6·4·2등급, 넘버스 2등급)으로만 낸다.
--   높은 등급은 개수당 값이 크니 기본 개수를 옛 값(5,12,25,50,90,150 — 9등급 기준)에서 줄였다(임시, 밸런스 때 다시)
-- 12-23 사용자 「처음 낮을 때도 마석이 너무 많이 든다 · 처음엔 쉽게」: 강화는 아래 ENHANCE_STONES 표(단계 상관없이 같은 개수, 등급만 다름)
--   예전: 1단계 +1 이 5개, +5 까지 약 145개(약 900마리) → 지금: +1 이 1개, +5 까지 약 17개(약 60마리)
--   ENHANCE_COST 는 제작·승계의 기본 개수로만 쓴다
Equipment.ENHANCE_STONES = { 1, 2, 3, 4, 5, 4, 6, 8, 10, 12, 8, 11, 14, 17, 20 } -- +1 … +15 를 만들 때 드는 개수(+6·+11 부터는 윗등급이라 개수는 다시 적게)
Equipment.ENHANCE_COST = { 2, 3, 4, 4, 4, 4 }
Equipment.NUMBERS_COST_MULT = 1.5

-- 승계: −2강, 어느 부위로든, 같은 단계 이상으로만, 받는 장비는 +0, 넘겨준 장비는 사라짐, 넘버스 제외
Equipment.INHERIT_LOSS = 2
Equipment.INHERIT_COST = 3 -- 받는 장비 단계 기본 비용 × 넘어가는 강화 수 × 이 값

function Equipment.enhanceMult(level: number, numbers: boolean?): number
	if numbers then
		return 1 + level * Equipment.PER_LEVEL_NUMBERS
	end
	local low = math.min(level, 10)
	local high = math.max(0, level - 10)
	return 1 + low * Equipment.PER_LEVEL + high * Equipment.PER_LEVEL_HIGH
end

function Equipment.enhanceCost(tier: number, level: number, numbers: boolean?): number
	if numbers then -- 넘버스는 예전 값 그대로(12 × 1.5 기준)
		return math.floor(12 * Equipment.NUMBERS_COST_MULT * (level + 1) ^ 1.4 + 0.5)
	end
	return Equipment.ENHANCE_STONES[level + 1] or Equipment.ENHANCE_STONES[#Equipment.ENHANCE_STONES]
end

-- 제작·승계의 기본 마석 개수
function Equipment.baseStones(tier: number): number
	return Equipment.ENHANCE_COST[tier] or 2
end

function Equipment.maxLevel(item): number
	local n = item and item.numbers
	if n then
		return if n >= 100 then Equipment.NUMBERS_CAP_HIGH else Equipment.NUMBERS_CAP_LOW
	end
	return #Equipment.ENHANCE
end

---------------------------------------------------------------- 드롭
-- 몬스터 한 마리가 장비를 떨굴 확률(급별). 단계는 층 단계, 정예 이상은 한 단계 위가 나올 때가 있다
Equipment.DROP = {
	normal = { chance = 0, up = 0 }, -- 12-23 사용자: 일반 몬스터는 소재만, 완성 장비는 정예·보스만(직업은 무작위 — 안 맞는 건 거래소로)
	elite = { chance = 0.3, up = 0.1 },
	guardian = { chance = 0.5, up = 0.15 }, -- 중간 보스·필드 수호자
	boss = { chance = 1.0, up = 0.25 },
}
Equipment.TIER6_RIFT_GUARDIAN = 0.02 -- 균열 수호자 → 6단계
Equipment.TIER6_FLOOR10_BOSS = 0.03 -- 10층 보스 → 6단계
Equipment.NUMBERS_RIFT_GUARDIAN = 0.33 -- 원작: 균열 수호자 드롭 넘버스 33%
-- 넘버스를 고를 때 번호가 작을수록 덜 나온다: 무게 = 번호^NUMBERS_WEIGHT_POW
Equipment.NUMBERS_WEIGHT_POW = 0.7

---------------------------------------------------------------- 넘버스 1차 20종
-- base: 기본 능력치를 몇 단계 장비 기준으로 줄지(네 자리 4, 세 자리 5, 두 자리 6, 한 자리 6×1.25)
-- opts: 고정 세부 스탯 / fx: 고유 효과 키(전투 쪽에서 구현) / use: 사용 효과(있으면 장비창에서 「사용」, 재사용 대기 초)
-- src: "원작" = 원작에 효과가 나온 것, "이름" = 원작엔 이름·번호만 있어 효과를 설계한 것
Equipment.NUMBERS = {
	{ no = 9999, name = "초심자의 행운", slot = "ring", src = "이름", opts = { luck = 25 }, fx = { dropRate = 0.05 }, desc = "행운이 깃든 꽃. 드롭률 +5%" },
	{ no = 9981, name = "조난자의 기력 반지", slot = "ring", src = "이름", opts = { endurance = 30, vigor = 30 }, fx = { staminaRegen = 0.3 }, desc = "기력 재생 +30%" },
	{ no = 9425, name = "서리혼령 가락지", slot = "ring", src = "이름", opts = { sense_frost = 15, res_frost = 20 }, fx = { frostOnHit = 0.08 }, desc = "공격할 때 8% 확률로 냉기 추가 피해" },
	{ no = 8820, name = "철벽", slot = "shield", src = "이름", opts = { bone = 30, physRes = 10 }, fx = { blockBonus = 0.15 }, desc = "방패로 막는 피해 +15%p" },
	{ no = 5991, name = "독사의 송곳니", slot = "weapon", kind = "dagger", src = "원작", opts = { cutting = 20 }, fx = { pierce = 0.2, poisonMult = 2 }, desc = "관통력 크게 상승, 이 무기로 입힌 중독 피해 2배" },
	{ no = 4819, name = "용암 방패", slot = "shield", src = "원작", opts = { res_fire = 30 }, fx = { fireAbsorbSoul = 0.5 }, desc = "화염 피해를 흡수해 그만큼 영혼력 회복, 화염 내성 +30" },
	{ no = 3402, name = "룩베르타의 비둘기 장화", slot = "boots", src = "원작", opts = { agi = 20 }, use = { cd = 40, fx = { resDouble = 3 } }, desc = "사용: 3초 동안 물리 내성·항마력 2배" },
	{ no = 3120, name = "두 번째 심장", slot = "armor", heavy = true, src = "원작", opts = { regen = 6 }, fx = { lethalGuard = 120 }, desc = "치명상을 입으면 한 번 버팀(재사용 120초)" },
	{ no = 3112, name = "수호자의 팔목 보호대", slot = "gloves", heavy = true, src = "원작", opts = { physRes = 8 }, fx = { dr = 0.05 }, use = { cd = 30, fx = { pushCleanse = 10 } }, desc = "받는 피해 −5% / 사용: 주변 적을 밀쳐내고 해로운 효과 해제" },
	{ no = 2988, name = "수호병단의 징표", slot = "shield", src = "원작", opts = { weight = 25 }, fx = { blockBonus = 0.25 }, desc = "막을 때 받는 충격 50%까지 감소" },
	{ no = 2578, name = "하늘갑주", slot = "armor", heavy = true, src = "원작", opts = {}, fx = { defMult = 1.6 }, desc = "옵션은 없지만 방어력이 아주 높다(기본 방어 ×1.6)" },
	{ no = 1911, name = "파벨러의 고장난 회중시계", slot = "ring", src = "원작", opts = { control = 20 }, use = { cd = 300, fx = { cdCut = { 0.7, 30 } } }, desc = "사용: 30초 동안 스킬 재사용 대기 70% 감소(재사용 5분)" },
	{ no = 989, name = "순환의 보주", slot = "weapon", kind = "staff", src = "원작", opts = { soul = 30, mana = 10 }, fx = { soulRegenUnhurt = 1.0 }, desc = "다치지 않은 동안 영혼력 회복 속도 2배" },
	{ no = 761, name = "로암의 용광로 망치", slot = "weapon", kind = "mace", src = "원작", opts = { str = 30, sense_fire = 10 }, fx = { fireOnHit = 0.25 }, desc = "공격할 때 물리 공격력의 25%만큼 화염 관통 피해 추가" },
	{ no = 760, name = "화룡의 반지", slot = "ring", src = "원작", opts = { sense_fire = 30, res_fire = 20 }, fx = {}, desc = "화염 특화" },
	{ no = 535, name = "극지 방패", slot = "shield", src = "이름", opts = { res_frost = 40, bone = 30 }, fx = { blockFrost = 0.5 }, desc = "막으면 공격한 적을 2초 둔화" },
	{ no = 87, name = "크라울의 악마분쇄기", slot = "weapon", kind = "mace", src = "이름", opts = { str = 45, weight = 30 }, fx = { demonDmg = 0.3 }, desc = "악마종에게 주는 피해 +30%" },
	{ no = 35, name = "나락갈퀴", slot = "weapon", kind = "dagger", src = "원작", opts = { agi = 40, cutting = 25 }, fx = { bleedOnHit = 0.15 }, desc = "한 쌍의 갈퀴. 공격할 때 15% 확률로 출혈" },
	{ no = 19, name = "이그제니스 마룡검", slot = "weapon", kind = "sword", src = "원작", opts = { str = 50, cutting = 40 }, fx = { physAmp = 0.25, toMagic = true }, desc = "물리 피해 +25%, 물리 내성이 높은 적에겐 마법 피해로 바뀜" },
	{ no = 16, name = "흑단 휘장", slot = "armor", heavy = false, src = "원작", opts = { agi = 30, hearing = 20 }, fx = { stealthAmp = 0.5 }, desc = "은신 중 스탯 상승, 은신 공격 피해 +50%" },
}
Equipment.NUMBERS_BY_NO = {}
for _, n in Equipment.NUMBERS do
	Equipment.NUMBERS_BY_NO[n.no] = n
end

-- 넘버스 사용 효과를 스킬처럼(12-04 컨펌: 스킬 바에 넣어 쓴다). id = "N_번호", 영혼력 소모 없음, 재사용 대기는 원작 수치
function Equipment.numbersSkill(id: string)
	if type(id) ~= "string" or string.sub(id, 1, 2) ~= "N_" then
		return nil
	end
	local n = Equipment.NUMBERS_BY_NO[tonumber(string.sub(id, 3)) or -1]
	if not n or not n.use then
		return nil
	end
	local desc = string.match(n.desc, "사용: ([^/]+)") or n.desc
	return { id = id, name = n.name, desc = desc, cd = n.use.cd, cost = 0, kind = "active", numbersUse = n.use, numbers = n.no, iconColor = Equipment.NUMBERS_COLOR }
end

---------------------------------------------------------------- 이름 만들기
-- 일반 장비: 「라이티늄 장검」「와이번 가죽 장화」. heavy: true = 중갑(방어구만)
-- item.mat(소재 id)가 있으면 그 소재 이름(제작·드롭 모두 소재를 정해 둔다), 없으면 단계 기본 이름
local Materials = require(script.Parent.Materials)
function Equipment.displayName(item): string
	if item.numbers then
		local n = Equipment.NUMBERS_BY_NO[item.numbers]
		return n and n.name or ("No." .. item.numbers)
	end
	local t = Equipment.TIERS[item.tier] or Equipment.TIERS[1]
	local m = item.mat and Materials.list[item.mat]
	local function matName(kind: string): string
		return if m then (m.gear or m.name) else t[kind]
	end
	local slot = item.slot
	if slot == "weapon" then
		local w = Equipment.WEAPONS[item.kind] or Equipment.WEAPONS.sword
		return matName(w.mat) .. " " .. w.name
	elseif slot == "shield" then
		return matName("metal") .. " 방패"
	elseif slot == "ring" then
		return matName("metal") .. " 반지"
	end
	local set = if item.heavy then Equipment.ARMOR_NAMES.heavy else Equipment.ARMOR_NAMES.light
	return matName(if item.heavy then "metal" else "leather") .. " " .. set[slot]
end

-- 단계·재질에 맞는 소재 하나를 무작위로(드롭 장비 이름용)
function Equipment.randomMat(rng: Random, tier: number, kind: string): string?
	local list = {}
	for id, m in Materials.list do
		if m.tier == tier and m.kind == kind then
			table.insert(list, id)
		end
	end
	table.sort(list)
	return if #list > 0 then list[rng:NextInteger(1, #list)] else nil
end

-- 장비가 쓰는 재질(무기는 종류, 방패·반지는 금속, 방어구는 중갑 금속·경갑 가죽)
function Equipment.matKind(slot: string, kind: string?, heavy: boolean?): string
	if slot == "weapon" then
		return (Equipment.WEAPONS[kind or "sword"] or Equipment.WEAPONS.sword).mat
	elseif slot == "shield" or slot == "ring" then
		return "metal"
	end
	return if heavy then "metal" else "leather"
end

---------------------------------------------------------------- 장비 한 개(저장 형식)
-- { uid, slot, tier(1~6), kind(무기 종류), heavy(방어구: true=중갑), level(강화), opts = { 스탯id = 값 }, numbers = 번호(넘버스만) }

local Stats = require(script.Parent.Stats)

local function optionPool(slot: string, tier: number)
	local bias = {}
	for _, id in Equipment.OPTION_BIAS[slot] or {} do
		bias[id] = true
	end
	local pool, total = {}, 0
	for id, s in Stats.list do
		if not Equipment.OPTION_EXCLUDE[id] and (s.rare ~= "super" or tier >= Equipment.OPTION_SUPER_MIN_TIER) then
			local w = if bias[id] then 3 else 1
			table.insert(pool, { id = id, w = w, rare = s.rare })
			total += w
		end
	end
	return pool, total
end

-- 새 일반 장비를 굴린다. rng: Random. kind/heavy 를 안 주면 무작위
-- 이 직업이 쓸 수 있는 장비로만: 방패를 못 드는 직업은 방패가 안 나오고, 무기는 그 직업 무기 중 하나
function Equipment.rollFor(rng: Random, job: string?, tier: number)
	local slots = {}
	for _, slot in Equipment.SLOTS do
		if slot ~= "shield" or Equipment.JOB_SHIELD[job or ""] then
			table.insert(slots, slot)
		end
	end
	local slot = slots[rng:NextInteger(1, #slots)]
	local kind = nil
	if slot == "weapon" then
		local kinds = {}
		for k in Equipment.JOB_WEAPONS[job or ""] or {} do
			table.insert(kinds, k)
		end
		table.sort(kinds)
		kind = if #kinds > 0 then kinds[rng:NextInteger(1, #kinds)] else nil
	end
	return Equipment.roll(rng, slot, tier, kind)
end

-- 정예·보스 드롭(12-23 사용자 「내 직업 걸로 확정 말고 그래야 거래소를 쓰지」): 네 직업 중 하나를 똑같은 확률로 고른 뒤 그 직업 장비를 굴린다
local DROP_JOBS = { "Archer", "Mage", "Rogue", "Warrior" }
function Equipment.rollDrop(rng: Random, tier: number)
	return Equipment.rollFor(rng, DROP_JOBS[rng:NextInteger(1, #DROP_JOBS)], tier)
end

function Equipment.roll(rng: Random, slot: string, tier: number, kind: string?, heavy: boolean?, mat: string?)
	local item = { slot = slot, tier = tier, level = 0, opts = {} }
	if slot == "weapon" then
		if not kind then
			local kinds = {}
			for k in Equipment.WEAPONS do
				table.insert(kinds, k)
			end
			table.sort(kinds)
			kind = kinds[rng:NextInteger(1, #kinds)]
		end
		item.kind = kind
	elseif slot ~= "shield" and slot ~= "ring" then
		item.heavy = if heavy == nil then rng:NextNumber() < 0.5 else heavy
	end
	item.mat = mat or Equipment.randomMat(rng, tier, Equipment.matKind(slot, item.kind, item.heavy))
	local range = Equipment.OPTION_COUNT[tier] or { 0, 1 }
	local count = rng:NextInteger(range[1], range[2]) + (if slot == "ring" then 1 else 0)
	local pool, total = optionPool(slot, tier)
	local scale = Equipment.OPTION_SCALE[tier] or 1
	for _ = 1, count do
		local r = rng:NextNumber() * total
		for _, p in pool do
			r -= p.w
			if r <= 0 then
				local mult = if p.rare == "super" then Equipment.OPTION_SUPER elseif p.rare then Equipment.OPTION_RARE else 1
				local v = rng:NextNumber(Equipment.OPTION_BASE[1], Equipment.OPTION_BASE[2]) * scale * mult
				item.opts[p.id] = (item.opts[p.id] or 0) + math.max(1, math.floor(v + 0.5))
				break
			end
		end
	end
	return item
end

-- 넘버스 한 개를 만든다(옵션 고정)
function Equipment.makeNumbers(no: number)
	local n = Equipment.NUMBERS_BY_NO[no]
	if not n then
		return nil
	end
	return { slot = n.slot, kind = n.kind, heavy = n.heavy, numbers = no, level = 0, opts = table.clone(n.opts) }
end

-- 넘버스가 기본 능력치를 몇 단계 장비 기준으로 받는지
local function numbersTier(no: number): (number, number)
	if no >= 1000 then
		return 4, 1
	elseif no >= 100 then
		return 5, 1
	elseif no >= 10 then
		return 6, 1
	end
	return 6, 1.25
end

-- 장비 한 개가 주는 기본 능력치(강화 반영) + 옵션
-- 반환: { atk, def, hp, move, dodge, block, opts }
-- 아이템 레벨(12-04): 단계 기본 × 강화 배율. 넘버스는 번호대 단계(세·네 자리 4·5, 두 자리 6, 한 자리 6 × 1.25) × 넘버스 강화 배율
--   종합 전투 지수 = 육체 + 정신 + 이능 + 착용 장비 아이템 레벨 합 × POWER_ITEM_WEIGHT
Equipment.ITEM_LEVEL = { 10, 25, 45, 70, 100, 140 }
Equipment.POWER_ITEM_WEIGHT = 0.5 -- 12-04 컨펌(중간): 6단계 +15 한 벌 ≈ +1,060
function Equipment.itemLevel(item): number
	local tier, extra = item.tier or 1, 1
	if item.numbers then
		tier, extra = numbersTier(item.numbers)
	end
	return math.floor(Equipment.ITEM_LEVEL[tier] * extra * Equipment.enhanceMult(item.level or 0, item.numbers ~= nil) + 0.5)
end

-- 방패로 칠 때의 공격력(같은 단계·강화 무기의 SHIELD_ATK 배) — 12-16 양손 자유 장착
function Equipment.shieldAtk(item): number
	local tier, extra = item.tier or 1, 1
	if item.numbers then
		tier, extra = numbersTier(item.numbers)
	end
	return Equipment.BASE.weaponAtk[tier] * Equipment.GRIP.SHIELD_ATK * Equipment.enhanceMult(item.level or 0, item.numbers ~= nil) * extra
end

function Equipment.statsOf(item)
	local tier, extra = item.tier or 1, 1
	if item.numbers then
		tier, extra = numbersTier(item.numbers)
	end
	local m = Equipment.enhanceMult(item.level or 0, item.numbers ~= nil) * extra
	local out = { atk = 0, def = 0, hp = 0, move = 0, dodge = 0, block = 0, opts = item.opts or {} }
	local slot = item.slot
	if slot == "weapon" then
		local w = Equipment.WEAPONS[item.kind] or Equipment.WEAPONS.sword
		out.atk = Equipment.BASE.weaponAtk[tier] * w.atk * m
	elseif slot == "shield" then
		out.def = Equipment.BASE.shieldDef[tier] * m
		out.block = Equipment.SHIELD_BLOCK
	elseif slot ~= "ring" then
		local light = not item.heavy
		out.def = Equipment.BASE.armorDef[tier] * m * (if light then Equipment.LIGHT_DEF else 1)
		if slot == "armor" then
			out.hp = Equipment.BASE.chestHp[tier] * m * (if light then Equipment.LIGHT_HP else 1)
		end
		if light then
			out.move = Equipment.LIGHT_MOVE
			out.dodge = Equipment.LIGHT_DODGE
		else
			out.move = Equipment.HEAVY_MOVE
		end
	end
	local n = item.numbers and Equipment.NUMBERS_BY_NO[item.numbers]
	if n and n.fx and n.fx.defMult then
		out.def *= n.fx.defMult
	end
	return out
end

return Equipment
