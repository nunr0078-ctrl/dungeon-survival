-- 희귀 보물 13종 (12-04, 형태만). 이름·나오는 곳·쓰임·판매가·확률·자리 수는 기획서 본문 「희귀 보물」 표(설계, 12-02 확정)
--   · 자리: 필드는 판마다 그 장소에 처음 들어설 때 3~5곳, 균열은 1~2곳. 자리마다 등급 확률(일반 40% · 희귀 12% · 전설 2%)로 나타난다
--   · 필드 자리는 들어선 뒤 시간을 두고 플레이어 둘레(35~110 스터드) 땅 위에 하나씩 — 다니는 길을 따라 흩어지게(설계)
--   · 가까이 가면 반짝이고(누구나 20 스터드), 감지 종족·도적 「도굴꾼의 감」은 80, 후각·육감 30 이상은 50 스터드 밖에서도 표시(설계)
--   · 쓰임(강화 재료·종족 강화 재료)은 5단계(장비)·6단계(종족 강화 NPC)에서 연결. 지금은 가방에 쌓이고 상점에 팔 수 있다
--   · 이번 판에 주운 보물은 파밍물: 쓰러지면 그 자리에 떨군다(마석·정수와 같음)
--   · 미믹(원작 희귀종: 상자 형태, [보물창고]): 필드 보물 자리의 5%는 상자로 위장한 미믹 — 잡으면 그 자리 보물을 떨군다(설계)
local Treasures = {}
-- 12-19 사용자 「적힌 대로 대장간 연결」: 강화할 때 넣는 보물(대장간 강화 칸 두 개 — 성공률 1개 + 보호 1개, 넣으면 사라짐)
--   enh.rate = 성공률 +%p · enh.guard = "down"(실패해도 단계가 안 떨어짐, 머큐리얼) | "destroy"(부서질 자리를 하락으로, 심연의 파편 — 성공률 +10%p 도)
--   마력이 깃든 얼음조각 「냉기 장비면 +10%p」는 장비에 속성이 생기면(아직 없음) 그때

Treasures.TIER = {
	common = { name = "일반", chance = 0.4, color = Color3.fromRGB(200, 220, 255) },
	rare = { name = "희귀", chance = 0.12, color = Color3.fromRGB(150, 120, 255) },
	legend = { name = "전설", chance = 0.02, color = Color3.fromRGB(255, 190, 70) },
}

Treasures.FIELD_SPOTS = { 3, 5 }
Treasures.RIFT_SPOTS = { 1, 2 }
Treasures.MIMIC = 0.05
Treasures.LIFE = 900 -- 필드 보물이 남아 있는 시간(초). 균열 보물은 균열과 함께 사라진다
Treasures.SEE = 20 -- 누구나 표시가 보이는 거리
Treasures.SENSE_STAT = 30 -- 후각·육감이 이 이상이면
Treasures.SENSE_STAT_RANGE = 50
Treasures.SENSE_SPECIAL_RANGE = 80 -- 감지 종족·「도굴꾼의 감」

-- 장소(placeOf 가 돌려주는 값) → 이름. rift = 균열 안(자리 1~2곳)
Treasures.PLACES = {
	F1 = { name = "1층 수정동굴" },
	F2W = { name = "2층 바위사막" },
	F5 = { name = "5층 대마경" },
	F6DOOM = { name = "6층 종말의 기억" },
	F7ICE = { name = "7층 아이스록" },
	F8 = { name = "8층 여명의 땅" },
	F9PRIME = { name = "9층 원시 정령의 땅" },
	F10 = { name = "10층 심연" },
	GREENMINE = { name = "1층 균열 녹색 탄광", rift = true },
	GLACIERCAVE = { name = "1층 균열 빙하굴", rift = true },
	STEELTOMB = { name = "1층 균열 강철의 묘", rift = true },
	WHITETEMPLE = { name = "3층 균열 백색신전", rift = true },
	DOPPELFOREST = { name = "4층 균열 도플갱어 숲", rift = true },
}

Treasures.list = {
	CrystalShard = { enh = { rate = 2 }, name = "수정 조각", tier = "common", place = "F1", use = "강화 성공률 +2%p", price = 20000, color = Color3.fromRGB(170, 140, 255), shape = "crystal" },
	GobQuartz = { enh = { rate = 5 }, name = "고블 쿼츠", tier = "rare", place = "GREENMINE", use = "강화 +5%p", price = 150000, color = Color3.fromRGB(120, 230, 120), shape = "crystal" },
	ManaIce = { enh = { rate = 5 }, name = "마력이 깃든 얼음조각", tier = "rare", place = "GLACIERCAVE", use = "강화 +5%p (냉기 장비면 +10%p)", price = 150000, color = Color3.fromRGB(160, 220, 255), shape = "shard" },
	Mercurial = { enh = { guard = "down" }, name = "머큐리얼 리퀴드", tier = "rare", place = "STEELTOMB", use = "강화 실패 시 하락 1회 방지", price = 300000, color = Color3.fromRGB(210, 214, 224), shape = "flask" },
	DesertRose = { enh = { rate = 2 }, name = "사막 장미 결정", tier = "common", place = "F2W", use = "강화 +2%p", price = 20000, color = Color3.fromRGB(230, 170, 140), shape = "rose" },
	EarthShard = { enh = { rate = 5 }, name = "땅의 파편", tier = "rare", place = "WHITETEMPLE", use = "드워프 룬 각인 재료 / 강화 +5%p", price = 200000, color = Color3.fromRGB(170, 130, 80), shape = "shard" },
	SealedMalice = { name = "봉인된 악의 조각", tier = "rare", place = "DOPPELFOREST", use = "인간 오러·요정 정령 강화 재료", price = 250000, color = Color3.fromRGB(120, 60, 160), shape = "shard" },
	CooledLavaHeart = { name = "식은 용암 심장", tier = "rare", place = "F5", use = "바바리안 혼령 각인 재료", price = 300000, color = Color3.fromRGB(200, 90, 50), shape = "heart" },
	OriginalSin = { name = "원죄", tier = "rare", place = "F6DOOM", use = "수인 영혼수 강화 재료", price = 300000, color = Color3.fromRGB(160, 30, 40), shape = "heart" },
	EternalDew = { enh = { rate = 3 }, name = "만년설 이슬", tier = "common", place = "F7ICE", use = "강화 +3%p", price = 50000, color = Color3.fromRGB(220, 240, 255), shape = "drop" },
	DawnDew = { enh = { rate = 8 }, name = "여명의 이슬", tier = "rare", place = "F8", use = "강화 +8%p", price = 500000, color = Color3.fromRGB(255, 220, 160), shape = "drop" },
	GoldenSand = { name = "황금 모래", tier = "rare", place = "F9PRIME", use = "종족 강화 6단계 공통 재료", price = 800000, color = Color3.fromRGB(240, 200, 80), shape = "pile" },
	AbyssShard = { enh = { guard = "destroy", rate = 10 }, name = "심연의 파편", tier = "legend", place = "F10", use = "강화 1회 파괴 방지 + 성공률 +10%p", price = 3000000, color = Color3.fromRGB(70, 40, 110), shape = "crystal" },
}

Treasures.byPlace = {} :: { [string]: string }
for id, t in Treasures.list do
	t.id = id
	Treasures.byPlace[t.place] = id
end

function Treasures.isTreasure(id: string): boolean
	return Treasures.list[id] ~= nil
end

-- 가진 보물 (개수, 상점 판매가 합)
function Treasures.count(items: { [string]: number }?): (number, number)
	local n, value = 0, 0
	for id, c in items or {} do
		local t = Treasures.list[id]
		if t and c > 0 then
			n += c
			value += c * t.price
		end
	end
	return n, value
end

return Treasures
