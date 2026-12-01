-- 종족 데이터: 원작 종족 5개(용인족 제외), 처음 접속할 때 균등 확률(각 20%)로 뽑는다.
-- 원칙: 어느 종족도 더 강하지 않다. 장점 하나 + 단점 하나로 플레이 스타일만 다르다. (수치는 임시값)
local Races = {}

Races.order = { "Human", "Barbarian", "Beastkin", "Fairy", "Dwarf" }

Races.list = {
	Human = {
		name = "인간",
		weight = 1,
		trait = "오러",
		desc = "장점: 치명타가 방어를 일부 무시한다.\n단점: 특화된 능력치가 없다.",
		bonus = { critArmorPen = 0.15 },
		color = Color3.fromRGB(235, 205, 160),
	},
	Barbarian = {
		name = "바바리안",
		weight = 1,
		trait = "혼령각인",
		desc = "장점: 최대 체력·근력이 높다.\n단점: 영혼력이 적어 스킬을 자주 못 쓴다.",
		bonus = { maxHp = 0.10, strength = 0.05, soulPower = -0.10 },
		color = Color3.fromRGB(205, 85, 60),
	},
	Beastkin = {
		name = "수인",
		weight = 1,
		trait = "야생 감각",
		desc = "장점: 이동속도가 빠르고 숨은 방을 잘 찾는다.\n단점: 방어력이 낮다.",
		bonus = { moveSpeed = 0.08, detect = 1, defense = -0.08 },
		color = Color3.fromRGB(190, 140, 80),
	},
	Fairy = {
		name = "요정",
		weight = 1,
		trait = "정령술",
		desc = "장점: 속성 피해가 높고 함정·숨은 적을 먼저 본다.\n단점: 최대 체력이 낮다.",
		bonus = { elementalDamage = 0.10, detect = 1, maxHp = -0.10 },
		color = Color3.fromRGB(120, 210, 150),
	},
	Dwarf = {
		name = "드워프",
		weight = 1,
		trait = "강철 골격",
		desc = "장점: 방어력이 높고 마석을 더 많이 캔다.\n단점: 이동속도가 느리다.",
		bonus = { defense = 0.10, manastoneGain = 0.10, moveSpeed = -0.06 },
		color = Color3.fromRGB(150, 150, 170),
	},
}

local totalWeight = 0
for _, id in Races.order do
	totalWeight += Races.list[id].weight
end
Races.totalWeight = totalWeight

-- 가중치 랜덤 뽑기(지금은 모두 같은 가중치 = 균등). rng는 Random 객체(없으면 새로 만든다).
function Races.roll(rng: Random?): string
	local r = (rng or Random.new()):NextNumber() * totalWeight
	for _, id in Races.order do
		r -= Races.list[id].weight
		if r <= 0 then
			return id
		end
	end
	return Races.order[1]
end

-- 지금 종족을 뺀 나머지 중에서 뽑는다 (다시 뽑기용: 같은 종족이 또 나오지 않게)
function Races.rollExcept(rng: Random?, exclude: string): string
	local total = totalWeight - (Races.list[exclude] and Races.list[exclude].weight or 0)
	local r = (rng or Random.new()):NextNumber() * total
	for _, id in Races.order do
		if id ~= exclude then
			r -= Races.list[id].weight
			if r <= 0 then
				return id
			end
		end
	end
	for _, id in Races.order do
		if id ~= exclude then
			return id
		end
	end
	return Races.order[1]
end

-- 처음 캐릭터를 만들 때 주는 무료 다시 뽑기 횟수
Races.FREE_REROLLS = 2

return Races
