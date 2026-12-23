-- 업적 스탯 (기획서 「스탯·성장」 탭 「업적 스탯」 표). 처음 한 번만 받는다. 달성하면 원작식 로그가 뜬다.
-- 「정신 +n」은 정신 아래 세부 스탯 「정신력」으로 준다(메인은 세부 합이라서).
-- src: 원작 / 추가(우리가 만든 것). ready = 지금 게임에서 조건을 감시하고 있는 것.
local Achievements = {}

Achievements.list = {
	hp2 = { text = "생명력이 2% 이하로 하락", reward = { mental = 1 }, src = "원작", ready = true },
	hp01 = { text = "생명력이 0.1% 이하로 하락", reward = { mental = 3 }, src = "원작", ready = true },
	revived = { text = "쓰러졌다가 파티원 부활로 살아남음", reward = { mental = 10 }, src = "원작", ready = true }, -- 같은 파티원이 일으켜 세웠을 때(12-11)
	stamina5 = { text = "기력이 5% 이하로 하락", reward = { mental = 1 }, src = "원작", ready = true },
	-- 플레이어 처치(12-11 사용자 확정): 쓰러뜨린 뒤 15초 안에 아무도 못 일으켜 실제로 죽었을 때 쓰러뜨린 사람에게 1회 · 먼저 공격·정당방위·현상금 사냥 전부 셈
	firstPK = { text = "첫 플레이어 처치", reward = { mental = 1 }, src = "원작", ready = true },
	pk10 = { text = "플레이어 처치 10회", reward = { mental = 1 }, src = "원작", ready = true },
	partyDeath = { text = "처음으로 파티원이 사망", reward = { mental = 1 }, src = "원작", ready = true }, -- 파티원이 실제로 죽을 때 같은 판의 다른 파티원 모두(12-11 사용자 확정)
	grade3 = { text = "첫 3등급 몬스터 처치", reward = { mental = 1 }, src = "원작", ready = true },
	grade1 = { text = "첫 1등급 몬스터 처치", reward = { soul = 10 }, src = "원작", ready = true },
	floor5 = { text = "5층 도달", reward = { soul = 20 }, src = "원작", ready = true },
	floor8 = { text = "8층 도달", reward = { soul = 50 }, src = "원작", ready = true }, -- 12-04: 8층에 처음 들어서면(예전 「심층 진입」 영혼력과 겹치지 않게)
	firstLord = { text = "첫 계층군주 처치", reward = { soul = 50 }, src = "원작", ready = true },
	-- 신화적인 발견(12-10 원작 조사): 원작은 「캐릭터가 신화의 일부를 목도하였습니다」 로그와 함께 발견한 수만큼 n/5 가 오른다.
	--   원작에 나온 것: 1/5 영혼력 +10(거대한 알), 2/5 영혼력 +20(1등급 원시 정령을 마주치기만 해도). 3/5 부터는 원작에 없음
	--   → 발견 대상은 아래 MYTH, 몇 번째 발견이냐로 myth1~3 을 준다(AchievementService.myth). 예전 blueEgg·primalSight 업적을 합침
	myth1 = { text = "신화적인 발견 (1/5)", reward = { soul = 10 }, src = "원작", ready = true },
	myth2 = { text = "신화적인 발견 (2/5)", reward = { soul = 20 }, src = "원작", ready = true },
	myth3 = { text = "신화적인 발견 (3/5)", reward = { soul = 30 }, src = "추가", ready = true }, -- 대상(용의 두개골)은 12-10 사용자 선택, +30 은 원작 +10·+20 다음 단계
	primeLand = { text = "9층 원시 정령의 땅 진입", reward = { res_earth = 10 }, src = "원작", ready = true },
	firstGuardian = { text = "처음 균열 수호자 처치", reward = { soul = 10 }, src = "추가", ready = true },
	firstElite = { text = "첫 정예 몬스터 처치", reward = { mental = 1 }, src = "추가", ready = true },
	fireOrb = { text = "불의 거울에서 불의 보주를 손에 쥠", reward = { res_fire = 10 }, src = "추가", ready = true }, -- 원작: 불의 거울 지하실의 불의 보주(보상은 설계)
	doomEnter = { text = "히든 필드 종말의 기억에 들어섬", reward = { soul = 15 }, src = "추가", ready = true }, -- 설계
	doomBeast = { text = "종말의 기억에서 짐승을 쓰러뜨림", reward = { mental = 5 }, src = "추가", ready = true }, -- 설계
	floor10Clear = { text = "처음 10층 클리어", reward = { soul = 50 }, src = "추가", ready = true },
	hardClear = { text = "하드 던전 첫 클리어", reward = { mental = 10 }, src = "추가", ready = true },
	-- 7단계 추가(12-11 사용자 선택): 원작에 없음, 보상은 정신력 +1
	firstBounty = { text = "첫 현상금 사냥", reward = { mental = 1 }, src = "추가", ready = true }, -- 약탈자를 쓰러뜨려 현상금을 처음 받음
	firstTrade = { text = "첫 1:1 거래", reward = { mental = 1 }, src = "추가", ready = true },
	firstSale = { text = "거래소에서 처음 물건이 팔림", reward = { mental = 1 }, src = "추가", ready = true },
	-- 업적 4차(12-11 사용자 선택, 원작에 없음): 하드 던전 네임드 · 최대 레벨
	namedFirst = { text = "첫 네임드 처치", reward = { soul = 20 }, src = "추가", ready = true }, -- 피해를 준 사람 모두
	named10 = { text = "네임드 10마리 처치", reward = { mental = 3 }, src = "추가", ready = true }, -- 누적 d.namedKills
	lv100 = { text = "레벨 100 달성", reward = { soul = 30 }, src = "추가", ready = true },
}

-- 희귀도(12-23 사용자 「희귀한 거일수록 아래」): 위가 흔하고 아래로 갈수록 드묾. 창은 못 이룬 것을 검은 그림자 + 「?」로 가린다
Achievements.TIERS = {
	{ name = "흔함", ids = { "firstElite", "stamina5", "hp2", "grade3", "firstTrade", "firstSale" } },
	{ name = "드묾", ids = { "floor5", "firstGuardian", "partyDeath", "revived", "floor8", "myth1", "fireOrb", "firstPK" } },
	{ name = "희귀", ids = { "hp01", "firstBounty", "primeLand", "grade1", "firstLord", "myth2", "floor10Clear", "doomEnter" } },
	{ name = "전설", ids = { "pk10", "myth3", "doomBeast", "hardClear", "namedFirst", "named10", "lv100" } },
}
Achievements.order = {}
for t, tier in Achievements.TIERS do
	for _, id in tier.ids do
		Achievements.list[id].tier = t
		table.insert(Achievements.order, id)
	end
end
for id, a in Achievements.list do
	a.id = id
end

-- 신화의 일부(발견 대상). 순서는 상관없이 발견한 수만큼 myth1 → myth2 → myth3
Achievements.MYTH = {
	egg = "6층 아틀란테의 거대한 푸른 알", -- 원작(1/5)
	primal = "9층 원시 정령", -- 원작(2/5)
	dragon = "7층 용의 심처, 거대한 용의 두개골", -- 12-10 사용자 선택(원작엔 3/5 없음)
}
Achievements.MYTH_STEPS = { "myth1", "myth2", "myth3" }
Achievements.MYTH_LOG = "캐릭터가 신화의 일부를 목도하였습니다" -- 원작 로그
-- 예전 업적 → 발견(이미 영혼력 받음, 12-10 합침)
Achievements.MYTH_LEGACY = { blueEgg = "egg", primalSight = "primal" }

return Achievements
