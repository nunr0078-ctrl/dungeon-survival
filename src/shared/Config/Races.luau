-- 종족 데이터: 원작 6종족, 처음 접속할 때 가중치 랜덤으로 뽑는다.
local Races = {}

Races.order = { "Human", "Barbarian", "Beastkin", "Fairy", "Dwarf", "Dragonkin" }

Races.list = {
	Human = {
		name = "인간",
		weight = 35,
		trait = "오러",
		desc = "낮은 확률로 오러 각성. 각성하면 검 공격이 방어 일부를 무시한다.",
		color = Color3.fromRGB(235, 205, 160),
	},
	Barbarian = {
		name = "바바리안",
		weight = 20,
		trait = "혼령각인",
		desc = "체력·근력이 높고, 혼령각인으로 몸에 힘을 새긴다.",
		color = Color3.fromRGB(205, 85, 60),
	},
	Beastkin = {
		name = "수인",
		weight = 20,
		trait = "영혼수 계약",
		desc = "영혼수와 계약해 싸운다. 부족마다 감각이 다르다.",
		color = Color3.fromRGB(190, 140, 80),
	},
	Fairy = {
		name = "요정",
		weight = 12,
		trait = "정령술",
		desc = "정령술을 쓰고, 함정과 숨은 적을 먼저 알아챈다.",
		color = Color3.fromRGB(120, 210, 150),
	},
	Dwarf = {
		name = "드워프",
		weight = 10,
		trait = "넘버스 친화",
		desc = "넘버스 아이템 효과가 1.5배.",
		color = Color3.fromRGB(150, 150, 170),
	},
	Dragonkin = {
		name = "용인족",
		weight = 3,
		trait = "용언",
		desc = "용언·용린·드래곤 피어. 가장 희귀한 종족.",
		color = Color3.fromRGB(150, 90, 220),
	},
}

local totalWeight = 0
for _, id in Races.order do
	totalWeight += Races.list[id].weight
end
Races.totalWeight = totalWeight

-- 가중치 랜덤 뽑기. rng는 Random 객체(없으면 새로 만든다).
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

return Races
