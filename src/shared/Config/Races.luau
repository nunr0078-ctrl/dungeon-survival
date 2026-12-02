-- 종족 데이터: 원작 종족 5개(용인족 제외), 처음 접속할 때 균등 확률(각 20%)로 뽑는다.
-- 원칙: 어느 종족도 더 강하지 않다. 장점(pro) 하나 + 단점(con) 하나로 플레이 스타일만 다르다. (수치는 임시값)
local Races = {}

Races.order = { "Human", "Barbarian", "Beastkin", "Fairy", "Dwarf" }

Races.list = {
	Human = {
		name = "인간",
		weight = 1,
		trait = "오러",
		pro = "오러: 치명타가 방어를 15% 무시",
		con = "특화된 능력치 없음",
		bonus = { critArmorPen = 0.15 },
		color = Color3.fromHex("FFF1C9"), -- 글자색(12-02 보석색 ②: 상아)
		accent = Color3.fromRGB(235, 205, 160), -- 몸 장식 색
	},
	Barbarian = {
		name = "바바리안",
		weight = 1,
		trait = "혼령각인",
		pro = "최대 체력 +10%, 근력 +5%",
		con = "영혼력 −10%",
		bonus = { maxHp = 0.10, strength = 0.05, soulPower = -0.10 },
		color = Color3.fromHex("FF1F44"), -- 루비
		accent = Color3.fromRGB(205, 85, 60),
	},
	Beastkin = {
		name = "수인",
		weight = 1,
		trait = "야생 감각",
		pro = "이동속도 +8%, 숨은 방 감지",
		con = "방어력 −8%",
		bonus = { moveSpeed = 0.08, detect = 1, defense = -0.08 },
		color = Color3.fromHex("FFA51F"), -- 호박
		accent = Color3.fromRGB(190, 140, 80),
	},
	Fairy = {
		name = "요정",
		weight = 1,
		trait = "정령술",
		pro = "속성 피해 +10%, 함정·숨은 적 감지",
		con = "최대 체력 −10%",
		bonus = { elementalDamage = 0.10, detect = 1, maxHp = -0.10 },
		color = Color3.fromHex("19F5A0"), -- 에메랄드
		accent = Color3.fromRGB(120, 210, 150),
	},
	Dwarf = {
		name = "드워프",
		weight = 1,
		trait = "강철 골격",
		pro = "방어력 +10%, 마석 획득 +10%",
		con = "이동속도 −6%",
		bonus = { defense = 0.10, manastoneGain = 0.10, moveSpeed = -0.06 },
		color = Color3.fromHex("5B8CFF"), -- 사파이어
		accent = Color3.fromRGB(150, 150, 170),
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
