-- 몬스터 데이터 (원작 1층 수정동굴 네 종, 전부 9등급). 수치는 프로토타입 임시값.
-- rank: normal(일반) · elite(정예) · guardian(균열 수호자) — 정수 드롭률·경험치 배수가 다르다
-- kind: goblin(거리 두고 돌 던지기·독 단검·덫) / ghoul(앉아 있다가 가까이 오면 셋이 함께 돌진)
--       gnome(진흙 인형, 숨어 있다가 3m 안에서 드러남) / wolf(빠른 무리, 냄새로 추적, 돌진 물기)
local Monsters = {}

Monsters.list = {
	Goblin = {
		name = "고블린", kind = "goblin", grade = 9, rank = "normal",
		hp = 70, atk = 7, def = 2, speed = 14,
		scale = 0.8, radius = 1.4, color = Color3.fromRGB(104, 140, 66),
		aggro = 26, leash = 60, attackRange = 5.5, windup = 0.35, cooldown = 1.3,
		keepAway = 9, throwRange = 24, throwCd = 2.4, projSpeed = 55, throwMult = 0.7,
		poison = { dps = 2, dur = 3 }, -- 독 묻은 단검
		exp = 12,
	},
	Ghoul = {
		name = "구울", kind = "ghoul", grade = 9, rank = "normal",
		hp = 150, atk = 11, def = 5, speed = 17,
		scale = 1, radius = 1.8, color = Color3.fromRGB(146, 150, 128),
		aggro = 11, leash = 55, attackRange = 5.5, windup = 0.4, cooldown = 1.4,
		exp = 25,
	},
	Gnome = {
		name = "노움", kind = "gnome", grade = 9, rank = "normal",
		hp = 80, atk = 13, def = 4, speed = 10,
		scale = 1, radius = 1.6, color = Color3.fromRGB(106, 84, 60),
		reveal = 9, -- 원작: 반경 3m 안에 들어와야 보인다 (1스터드 ≈ 0.35m)
		leash = 40, attackRange = 6, windup = 0.6, cooldown = 2.0,
		exp = 18,
	},
	BladeWolf = {
		name = "칼날늑대", kind = "wolf", grade = 9, rank = "normal",
		hp = 90, atk = 9, def = 3, speed = 22,
		scale = 1, radius = 1.7, color = Color3.fromRGB(86, 96, 116),
		aggro = 34, smell = 18, leash = 70, attackRange = 9, windup = 0.35, cooldown = 1.6,
		lungeSpeed = 50, lungeTime = 0.22,
		exp = 20,
	},
}

-- 2층 고블린 숲 (원작: 나무위키 설정/미궁, 원작 12~14화, 영문 위키 Bestiary/Rank 9)
--   고블린 검사: 변이종, 60cm쯤 되는 시미터(고블린 단검보다 훨씬 김), 뒤로 돌아 들어와 휘둘러 벤다
--   고블린 궁수: 변이종, 하프 닮은 작은 나무 활, 독(마비 독) 화살촉, 은신 마법(멈춰 있을수록 투명)
--   홉고블린: 7등급, 숲 외곽부에 출현. 원작에 생김새·패턴 없음 → 설계: 고블린보다 훨씬 큰 개체,
--            고블린 무기(작은 양날 손도끼)를 키운 큰 양날 도끼, 가끔 앞쪽 땅을 내려찍어 밀쳐냄
Monsters.list.GoblinSword = {
	name = "고블린 검사", kind = "goblin_sword", grade = 9, rank = "normal",
	hp = 110, atk = 10, def = 3, speed = 15,
	scale = 0.85, radius = 1.4, color = Color3.fromRGB(96, 128, 62),
	aggro = 26, leash = 60, attackRange = 7, windup = 0.4, cooldown = 1.5,
	exp = 16,
}
Monsters.list.GoblinArcher = {
	name = "고블린 궁수", kind = "goblin_archer", grade = 9, rank = "normal",
	hp = 60, atk = 8, def = 1, speed = 13,
	scale = 0.8, radius = 1.4, color = Color3.fromRGB(110, 132, 74),
	aggro = 32, leash = 64, attackRange = 5, windup = 0.5, cooldown = 1.6,
	keepAway = 18, shootRange = 36, shootCd = 2.4, projSpeed = 95,
	poison = { dps = 3, dur = 4 }, slow = { mult = 0.7, dur = 1.5 }, -- 독 화살촉(마비 독 → 잠깐 둔해짐)
	stealthAfter = 1.5, -- 쏘고 나서 멈춰 있으면 이만큼 뒤 은신
	exp = 16,
}
Monsters.list.Hobgoblin = {
	name = "홉고블린", kind = "hobgoblin", grade = 7, rank = "normal",
	hp = 420, atk = 22, def = 9, speed = 15,
	scale = 1.5, radius = 2.2, color = Color3.fromRGB(88, 112, 60),
	aggro = 28, leash = 64, attackRange = 7, windup = 0.5, cooldown = 1.6,
	slam = { cd = 8, windup = 0.9, reach = 4, radius = 7, mult = 1.8, knock = 7, stagger = 0.5 },
	exp = 60,
}

-- 2층 짐승의 소굴 (원작: 이름·등급만 있음 → 생김새·패턴은 세계관에 맞춰 설계)
--   9등급 거대칼날늑대·핏빛칼날늑대·벽두더지·벽두더지 여왕·반달바위곰·불카르, 8등급 샤벨타이거·웨어울프(경험치 2배)
--   bleed = 플레이어 출혈(초당 피해, 초). leash 를 길게: 미로 길을 돌아오느라 직선거리가 멀어져도 쫓는다
Monsters.list.GiantBladeWolf = {
	name = "거대칼날늑대", kind = "wolf", grade = 9, rank = "normal",
	hp = 230, atk = 14, def = 6, speed = 19,
	scale = 1.5, radius = 2.4, color = Color3.fromRGB(78, 86, 104),
	aggro = 30, smell = 18, leash = 110, attackRange = 11, windup = 0.45, cooldown = 1.9,
	lungeSpeed = 46, lungeTime = 0.26,
	exp = 28,
}
Monsters.list.BloodBladeWolf = {
	name = "핏빛칼날늑대", kind = "wolf", grade = 9, rank = "normal",
	hp = 110, atk = 11, def = 3, speed = 23,
	scale = 1.05, radius = 1.8, color = Color3.fromRGB(128, 46, 42),
	aggro = 34, smell = 20, leash = 110, attackRange = 9, windup = 0.32, cooldown = 1.5,
	lungeSpeed = 52, lungeTime = 0.22, bleed = { dps = 3, dur = 4 },
	exp = 22,
}
Monsters.list.WallMole = {
	name = "벽두더지", kind = "mole", look = "mole", grade = 9, rank = "normal",
	hp = 75, atk = 9, def = 2, speed = 16,
	scale = 0.9, radius = 1.5, color = Color3.fromRGB(92, 80, 72),
	reveal = 14, -- 굴 흙더미에 파묻혀 있다가 가까이 오면 튀어나온다(설계)
	leash = 50, attackRange = 5.5, windup = 0.35, cooldown = 1.2,
	exp = 14,
}
Monsters.list.WallMoleQueen = {
	name = "벽두더지 여왕", kind = "mole", look = "mole", grade = 9, rank = "normal",
	hp = 280, atk = 14, def = 5, speed = 14,
	scale = 1.7, radius = 2.4, color = Color3.fromRGB(110, 92, 84),
	reveal = 18, leash = 50, attackRange = 7, windup = 0.5, cooldown = 1.6,
	exp = 30,
}
Monsters.list.HalfMoonRockBear = {
	name = "반달바위곰", kind = "bear", look = "bear", grade = 9, rank = "normal",
	hp = 360, atk = 18, def = 12, speed = 14,
	scale = 1.4, radius = 2.6, color = Color3.fromRGB(48, 42, 40),
	aggro = 24, leash = 90, attackRange = 7, windup = 0.6, cooldown = 1.8,
	slam = { cd = 9, windup = 1.0, reach = 3, radius = 6, mult = 1.6, knock = 6, stagger = 0.5 },
	exp = 30,
}
Monsters.list.Vulkar = {
	name = "불카르", kind = "wolf", look = "vulkar", grade = 9, rank = "normal",
	hp = 85, atk = 10, def = 2, speed = 20,
	scale = 1, radius = 1.8, color = Color3.fromRGB(70, 58, 50),
	aggro = 36, smell = 0, leash = 100, attackRange = 14, windup = 0.45, cooldown = 2.2,
	lungeSpeed = 60, lungeTime = 0.24, -- 높이 떠 있다가 덮쳐 내려온다(설계)
	exp = 18,
}
Monsters.list.SaberTiger = {
	name = "샤벨타이거", kind = "wolf", look = "tiger", grade = 8, rank = "normal",
	hp = 440, atk = 26, def = 8, speed = 24,
	scale = 1.45, radius = 2.4, color = Color3.fromRGB(196, 138, 70),
	aggro = 34, smell = 16, leash = 120, attackRange = 13, windup = 0.5, cooldown = 2.0,
	lungeSpeed = 62, lungeTime = 0.26, bleed = { dps = 5, dur = 4 },
	exp = 70,
}
Monsters.list.Werewolf = {
	name = "웨어울프", kind = "werewolf", look = "werewolf", grade = 8, rank = "normal",
	hp = 480, atk = 21, def = 9, speed = 21,
	scale = 1.5, radius = 2.0, color = Color3.fromRGB(88, 84, 86),
	aggro = 32, leash = 120, attackRange = 6.5, windup = 0.3, cooldown = 0.9,
	lungeRange = 16, lungeCd = 6, lungeSpeed = 55, lungeTime = 0.24, bleed = { dps = 4, dur = 3 },
	exp = 70,
}

-- 훈련장 허수아비(광장): 죽지 않고, 보상 없음. 치면 훈련 횟수가 쌓인다(TrainingService)
Monsters.list.Dummy = {
	name = "허수아비", kind = "dummy", grade = 9, rank = "dummy", dummy = true,
	hp = 1000, atk = 0, def = 0, speed = 0,
	scale = 1, radius = 1.4, color = Color3.fromRGB(176, 140, 88),
	leash = 0, attackRange = 0, windup = 1, cooldown = 1,
	exp = 0,
}

-- 정예: 일반 몬스터의 강화판(이름 앞 ◆, 금빛 윤곽). 무리마다 groupChance 확률로 하나가 정예로 나온다(설계)
-- 정수 드롭률·경험치는 rank = "elite" 기준(Essences.DROP·exp 배수)
Monsters.ELITE = { groupChance = 0.2, hp = 3.5, atk = 1.5, def = 1.5, scale = 1.25, speed = 1.05, exp = 3, reach = 1.1 }

local eliteCache = {}
function Monsters.elite(id: string)
	local cached = eliteCache[id]
	if cached then
		return cached
	end
	local base = Monsters.list[id]
	if not base then
		return nil
	end
	local E = Monsters.ELITE
	local e = table.clone(base)
	e.rank = "elite"
	e.elite = true
	e.hp = math.floor(base.hp * E.hp)
	e.atk = base.atk * E.atk
	e.def = base.def * E.def
	e.scale = base.scale * E.scale
	e.radius = base.radius * E.scale
	e.speed = base.speed * E.speed
	e.attackRange = base.attackRange * E.reach
	e.exp = if base.exp then math.floor(base.exp * E.exp) else nil
	eliteCache[id] = e
	return e
end

-- 마석 상점 판매가(개당, 설계). 몬스터는 돈을 떨구지 않는다 — 돈은 마석·전리품을 상점에 팔아서 번다
Monsters.MANASTONE_PRICE = 100

-- 마석 드롭(등급별 확률·개수) — 설계. 정수 지우기·강화·제작에 쓴다. 노움 정수 패시브·드워프는 확률이 오른다
Monsters.MANASTONE = {
	[9] = { chance = 0.08, amount = 1 }, [8] = { chance = 0.10, amount = 1 }, [7] = { chance = 0.12, amount = 2 },
	[6] = { chance = 0.14, amount = 3 }, [5] = { chance = 0.16, amount = 5 }, [4] = { chance = 0.18, amount = 8 },
	[3] = { chance = 0.20, amount = 12 }, [2] = { chance = 0.25, amount = 20 }, [1] = { chance = 0.30, amount = 40 },
}

-- 고블린 덫: 밟으면 피해 + 잠깐 묶임 + 중독
Monsters.TRAP = { damage = 10, root = 1.2, poison = { dps = 2, dur = 4 }, radius = 2.4 }

return Monsters
