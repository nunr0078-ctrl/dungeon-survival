-- 업적 스탯 (기획서 「스탯·성장」 탭 「업적 스탯」 표). 처음 한 번만 받는다. 달성하면 원작식 로그가 뜬다.
-- 「정신 +n」은 정신 아래 세부 스탯 「정신력」으로 준다(메인은 세부 합이라서).
-- src: 원작 / 추가(우리가 만든 것). ready = 지금 게임에서 조건을 감시하고 있는 것.
local Achievements = {}

Achievements.list = {
	hp2 = { text = "생명력이 2% 이하로 하락", reward = { mental = 1 }, src = "원작", ready = true },
	hp01 = { text = "생명력이 0.1% 이하로 하락", reward = { mental = 3 }, src = "원작", ready = true },
	revived = { text = "쓰러졌다가 파티원 부활로 살아남음", reward = { mental = 10 }, src = "원작" },
	stamina5 = { text = "기력이 5% 이하로 하락", reward = { mental = 1 }, src = "원작", ready = true },
	firstPK = { text = "첫 플레이어 처치", reward = { mental = 1 }, src = "원작" },
	pk10 = { text = "플레이어 처치 10회", reward = { mental = 1 }, src = "원작" },
	partyDeath = { text = "처음으로 파티원이 사망", reward = { mental = 1 }, src = "원작" },
	grade3 = { text = "첫 3등급 몬스터 처치", reward = { mental = 1 }, src = "원작", ready = true },
	grade1 = { text = "첫 1등급 몬스터 처치", reward = { soul = 10 }, src = "원작", ready = true },
	floor5 = { text = "5층 도달", reward = { soul = 20 }, src = "원작", ready = true },
	floor8 = { text = "8층 도달", reward = { soul = 50 }, src = "원작", ready = true }, -- 12-04: 8층에 처음 들어서면(예전 「심층 진입」 영혼력과 겹치지 않게)
	firstLord = { text = "첫 계층군주 처치", reward = { soul = 50 }, src = "원작", ready = true },
	myth1 = { text = "신화적인 발견 1/5", reward = { soul = 10 }, src = "원작" },
	myth2 = { text = "신화적인 발견 2/5", reward = { soul = 20 }, src = "원작" },
	myth3 = { text = "신화적인 발견 3/5", reward = { soul = 30 }, src = "원작" },
	primeLand = { text = "9층 원시 정령의 땅 진입", reward = { res_earth = 10 }, src = "원작", ready = true },
	primalSight = { text = "원시 정령 목격 — 신화의 일부", reward = { soul = 20 }, src = "원작", ready = true }, -- 보상은 설계
	firstGuardian = { text = "처음 균열 수호자 처치", reward = { soul = 10 }, src = "추가", ready = true },
	firstElite = { text = "첫 정예 몬스터 처치", reward = { mental = 1 }, src = "추가", ready = true },
	fireOrb = { text = "불의 거울에서 불의 보주를 손에 쥠", reward = { res_fire = 10 }, src = "추가", ready = true }, -- 원작: 불의 거울 지하실의 불의 보주(보상은 설계)
	blueEgg = { text = "아틀란테에서 거대한 푸른 알을 목격", reward = { soul = 10 }, src = "원작", ready = true },
	doomEnter = { text = "히든 필드 종말의 기억에 들어섬", reward = { soul = 15 }, src = "추가", ready = true }, -- 설계
	doomBeast = { text = "종말의 기억에서 짐승을 쓰러뜨림", reward = { mental = 5 }, src = "추가", ready = true }, -- 설계
	floor10Clear = { text = "처음 10층 클리어", reward = { soul = 50 }, src = "추가", ready = true },
	hardClear = { text = "하드 던전 첫 클리어", reward = { mental = 10 }, src = "추가" },
}

Achievements.order = {
	"hp2", "hp01", "revived", "stamina5", "firstPK", "pk10", "partyDeath", "grade3", "grade1",
	"floor5", "floor8", "firstLord", "myth1", "myth2", "myth3", "primeLand", "primalSight",
	"firstGuardian", "firstElite", "fireOrb", "blueEgg", "floor10Clear", "hardClear",
}
for id, a in Achievements.list do
	a.id = id
end

return Achievements
