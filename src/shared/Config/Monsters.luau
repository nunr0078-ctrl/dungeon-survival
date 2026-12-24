-- 몬스터 데이터 (원작 1층 수정동굴 네 종, 전부 9등급). 수치는 프로토타입 임시값.
-- rank: normal(일반) · elite(정예) · guardian(균열 수호자) — 정수 드롭률·경험치 배수가 다르다
-- kind: goblin(거리 두고 돌 던지기·독 단검·덫) / ghoul(앉아 있다가 가까이 오면 셋이 함께 돌진)
--       gnome(진흙 인형, 숨어 있다가 3m 안에서 드러남) / wolf(빠른 무리, 냄새로 추적, 돌진 물기)
local Progression = require(script.Parent.Progression)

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
	hp = 700, atk = 26, def = 10, speed = 15,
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

-- 2층 망자의 땅 (원작: 나무위키 설정/몬스터·미궁, 원작 23·24·110화, 영문 위키 Bestiary)
--   원작에 있는 것: 스켈레톤 물량·변종(전사·궁수·메이지)·갈비뼈 사이 핵 / 밴시 먼저 안 침·「원한의 징표」·물리로 잡기 어려움 /
--   해골쥐 전투력 없음 / 데스핀드 3m 인간형·칼과 방패 팔·느림·영역 밖은 안 쫓음·재생·구울 소환·넘어지면 못 일어남 /
--   키메라 울프 근육질·여러 머리·무력화 / 구울로드 엘더 구울 거느림 / 듀라한 물리 내성 매우 높음
--   physRes = 물리 피해 감소(마법·속성은 그대로). 그 밖의 수치·패턴은 설계
Monsters.list.Skeleton = {
	name = "스켈레톤", kind = "skeleton", look = "skeleton", grade = 9, rank = "normal",
	hp = 60, atk = 8, def = 2, speed = 15,
	scale = 1, radius = 1.4, color = Color3.fromRGB(214, 206, 186),
	aggro = 26, leash = 60, attackRange = 5.5, windup = 0.4, cooldown = 1.4,
	exp = 10,
}
Monsters.list.SkeletonWarrior = {
	name = "스켈레톤 전사", kind = "skeleton", look = "skeleton", gear = "sword", grade = 9, rank = "normal",
	hp = 120, atk = 11, def = 6, speed = 14,
	scale = 1.1, radius = 1.5, color = Color3.fromRGB(200, 192, 172),
	aggro = 26, leash = 60, attackRange = 6, windup = 0.45, cooldown = 1.5,
	exp = 16,
}
Monsters.list.SkeletonArcher = {
	name = "스켈레톤 아처", kind = "archer", look = "skeleton", gear = "bow", grade = 9, rank = "normal",
	hp = 55, atk = 9, def = 1, speed = 13,
	scale = 1, radius = 1.4, color = Color3.fromRGB(210, 202, 182),
	aggro = 32, leash = 64, attackRange = 5, windup = 0.5, cooldown = 1.6,
	keepAway = 16, shootRange = 34, shootCd = 2.2, projSpeed = 90,
	exp = 14,
}
Monsters.list.SkeletonMage = {
	name = "스켈레톤 메이지", kind = "archer", look = "skeleton", gear = "staff", grade = 9, rank = "normal",
	hp = 60, atk = 13, def = 1, speed = 12,
	scale = 1, radius = 1.4, color = Color3.fromRGB(196, 190, 176),
	aggro = 32, leash = 64, attackRange = 5, windup = 0.6, cooldown = 1.8,
	keepAway = 18, shootRange = 30, shootCd = 3.2, projSpeed = 55, bolt = Color3.fromRGB(150, 120, 230),
	exp = 18,
}
Monsters.list.Banshee = {
	name = "밴시", kind = "banshee", look = "banshee", grade = 9, rank = "normal",
	hp = 140, atk = 12, def = 2, speed = 15, physRes = 0.6,
	scale = 1.1, radius = 1.6, color = Color3.fromRGB(176, 196, 210),
	aggro = 0, leash = 9999, attackRange = 11, windup = 0.9, cooldown = 3,
	exp = 20,
}
Monsters.list.SkullRat = {
	name = "해골쥐", kind = "critter", look = "rat", grade = 9, rank = "normal",
	hp = 12, atk = 0, def = 0, speed = 12,
	scale = 0.7, radius = 0.9, color = Color3.fromRGB(206, 198, 180),
	aggro = 0, leash = 0, attackRange = 0, windup = 1, cooldown = 1,
	exp = 2,
}
Monsters.list.ElderGhoul = {
	name = "엘더 구울", kind = "skeleton", look = "ghoul", grade = 8, rank = "normal",
	hp = 210, atk = 15, def = 6, speed = 18,
	scale = 1.15, radius = 1.9, color = Color3.fromRGB(110, 116, 98),
	aggro = 24, leash = 70, attackRange = 5.5, windup = 0.35, cooldown = 1.3,
	exp = 30,
}
Monsters.list.GhoulLord = {
	name = "구울로드", kind = "skeleton", look = "ghoul", grade = 8, rank = "normal",
	hp = 520, atk = 22, def = 10, speed = 15,
	scale = 1.7, radius = 2.6, color = Color3.fromRGB(88, 92, 80),
	aggro = 26, leash = 80, attackRange = 7, windup = 0.55, cooldown = 1.7,
	slam = { cd = 10, windup = 1.0, reach = 3, radius = 7, mult = 1.6, knock = 6, stagger = 0.5 },
	exp = 70,
}
Monsters.list.Deathfiend = {
	name = "데스핀드", kind = "deathfiend", look = "deathfiend", grade = 8, rank = "normal",
	hp = 620, atk = 24, def = 14, speed = 9,
	scale = 2.0, radius = 2.8, color = Color3.fromRGB(92, 88, 84),
	aggro = 24, leash = 34, attackRange = 8, windup = 0.7, cooldown = 1.9,
	regen = 0.04, regenDelay = 2, -- 「육체보존」: 맞지 않으면 초당 최대 체력 4% 회복(원작: 치명상 아니면 바로 아묾)
	summon = { id = "Ghoul", count = 2, cd = 18, max = 6 }, -- 「망자의 부름」: 땅에서 구울을 불러낸다
	stunMult = 2.5, -- 넘어뜨리면 혼자 못 일어난다 → 기절이 길게 간다
	homeLeash = true, -- 영역(집)에서 멀어지면 안 쫓는다
	exp = 70,
}
Monsters.list.ChimeraWolf = {
	name = "키메라 울프", kind = "wolf", look = "chimera", grade = 8, rank = "normal",
	hp = 460, atk = 24, def = 8, speed = 22,
	scale = 1.5, radius = 2.4, color = Color3.fromRGB(96, 74, 62),
	aggro = 32, smell = 16, leash = 90, attackRange = 12, windup = 0.55, cooldown = 2.2,
	lungeSpeed = 56, lungeTime = 0.26, lungeStun = 1.0, -- 무력화: 덮쳐 물면 잠깐 기절
	exp = 70,
}
Monsters.list.Dullahan = {
	name = "듀라한", kind = "werewolf", look = "dullahan", grade = 7, rank = "normal",
	hp = 900, atk = 30, def = 12, speed = 17, physRes = 0.55,
	scale = 1.6, radius = 2.2, color = Color3.fromRGB(46, 48, 56),
	aggro = 30, leash = 90, attackRange = 7.5, windup = 0.55, cooldown = 1.5,
	lungeRange = 22, lungeCd = 7, lungeSpeed = 60, lungeTime = 0.3, -- 망령 돌격(설계)
	exp = 120,
}

-- 2층 바위사막 (원작: 나무위키 설정/미궁·몬스터, 원작 27·101·456화, 영문 위키 Second Floor·Bestiary)
--   원작에 있는 것: 노움 「동화」 은신(3m) / 노움 변이종 = 타락한 노움 / 코볼트·코볼트 방패병 「3종 세트」 /
--   스톤골렘 「진압」(못 움직이게, 맞으면 풀림)·둔기에 약함·내핵 / 거석병·샌드맨 이름과 등급 / 샌드웜은 특정 지역에만 /
--   데쓰웜 5등급 상위 변이종, 샌드웜을 잡고 조건이 맞으면 땅이 흔들리고 모래폭풍 → 상체만 솟는다
--   그 밖의 생김새·수치·패턴은 설계(둔기 약점은 무기 종류가 아직 없어 보류)
Monsters.list.Kobold = {
	name = "코볼트", kind = "kobold", look = "kobold", grade = 9, rank = "normal",
	hp = 70, atk = 10, def = 3, speed = 16,
	scale = 0.9, radius = 1.3, color = Color3.fromRGB(132, 86, 58),
	aggro = 26, leash = 60, attackRange = 6.5, windup = 0.4, cooldown = 1.3, -- 짧은 창으로 찌른다(설계)
	exp = 12,
}
Monsters.list.KoboldShield = {
	name = "코볼트 방패병", kind = "kobold", look = "kobold", gear = "shield", grade = 9, rank = "normal",
	hp = 130, atk = 9, def = 8, speed = 14,
	scale = 1, radius = 1.5, color = Color3.fromRGB(118, 78, 54),
	aggro = 26, leash = 60, attackRange = 5.5, windup = 0.45, cooldown = 1.5,
	frontGuard = 0.6, -- 정면에서 들어온 물리 공격은 방패로 60% 막는다(설계) → 옆·뒤를 노려야 한다
	exp = 16,
}
Monsters.list.CorruptedGnome = {
	name = "타락한 노움", kind = "gnome", grade = 9, rank = "normal",
	hp = 120, atk = 18, def = 5, speed = 11,
	scale = 1.1, radius = 1.7, color = Color3.fromRGB(70, 58, 74),
	reveal = 9, -- 노움 변이종: 「동화」 그대로(원작)
	leash = 45, attackRange = 6, windup = 0.55, cooldown = 1.8,
	exp = 26,
}
Monsters.list.StoneGolem = {
	name = "스톤골렘", kind = "golem", look = "golem", grade = 8, rank = "normal",
	hp = 700, atk = 26, def = 18, speed = 9,
	scale = 1.9, radius = 2.8, color = Color3.fromRGB(94, 90, 84),
	aggro = 24, leash = 70, attackRange = 7.5, windup = 0.6, cooldown = 1.9,
	-- 「진압」(원작 액티브): 상대를 못 움직이게 한다. 피해를 1이라도 입으면 풀린다(원작). 사거리·최대 시간은 설계
	suppress = { cd = 12, windup = 0.8, range = 18, dur = 6 },
	slam = { cd = 9, windup = 1.1, reach = 3, radius = 8, mult = 1.3, knock = 3, stagger = 0.3 }, -- 두 팔 내려찍기(설계)
	exp = 70,
}
Monsters.list.MegalithSoldier = {
	name = "거석병", kind = "golem", look = "megalith", grade = 8, rank = "normal",
	hp = 560, atk = 28, def = 14, speed = 11,
	scale = 1.8, radius = 2.4, color = Color3.fromRGB(72, 70, 70),
	aggro = 26, leash = 70, attackRange = 8.5, windup = 0.65, cooldown = 1.7,
	slam = { cd = 7, windup = 0.9, reach = 4, radius = 6, mult = 1.5, knock = 10, stagger = 0.6 }, -- 선돌 휘둘러 내려찍기(설계)
	exp = 65,
}
Monsters.list.Sandman = {
	name = "샌드맨", kind = "archer", look = "sandman", grade = 8, rank = "normal",
	hp = 300, atk = 18, def = 6, speed = 15,
	scale = 1.3, radius = 1.8, color = Color3.fromRGB(170, 140, 96),
	aggro = 30, leash = 70, attackRange = 6, windup = 0.5, cooldown = 1.6,
	keepAway = 12, shootRange = 28, shootCd = 2.6, projSpeed = 60, bolt = Color3.fromRGB(196, 164, 112),
	slow = { mult = 0.65, dur = 2 }, -- 모래 뿌리기(설계): 맞으면 잠깐 느려진다
	stealthAfter = 5, hideIdle = true, -- 가만히 있으면 모래에 녹아든다(설계)
	exp = 55,
}
Monsters.list.Sandworm = {
	name = "샌드웜", kind = "worm", look = "worm", grade = 8, rank = "normal",
	hp = 420, atk = 22, def = 8, speed = 22,
	scale = 1.4, radius = 2.4, color = Color3.fromRGB(150, 118, 84),
	aggro = 40, leash = 110, homeLeash = true, attackRange = 9, windup = 0.5, cooldown = 1.6,
	-- 모래 속으로 다가와 발밑에서 솟구쳐 문다 → 잠깐 드러나 있다가 다시 파고든다(설계). 모래 속에선 맞지 않는다
	emerge = { trigger = 3.5, windup = 0.9, radius = 7, mult = 1.4, knock = 6, stagger = 0.5, surface = 4, cd = 2 },
	exp = 60,
}
Monsters.list.Deathworm = {
	name = "데쓰웜", kind = "deathworm", look = "deathworm", grade = 5, rank = "normal",
	hp = 6000, atk = 97, def = 24, speed = 0,
	scale = 3, radius = 6, color = Color3.fromRGB(118, 92, 66),
	aggro = 80, leash = 120, attackRange = 16, windup = 0.8, cooldown = 2.2,
	slam = { cd = 8, windup = 1.4, reach = 5, radius = 14, mult = 1.5, knock = 14, stagger = 0.8 }, -- 몸통 내려찍기(설계)
	shootRange = 60, shootCd = 3, projSpeed = 70, bolt = Color3.fromRGB(186, 150, 96), slow = { mult = 0.6, dur = 2.5 }, -- 모래 토하기(설계)
	burrowAfter = 40, -- 둘레에 아무도 없이 이만큼 지나면 다시 파고든다(설계)
	exp = 900,
}

-- 3층 순례자의 길 (원작 근거는 Config/Floor3.luau 머리말)
--   원작에 있는 것: 이름·등급·사는 필드, 웜스톤 「저체온증」, 아이안트로 무리·「균형추」(넉백 면역), 오크 전사 피지컬,
--   프로그맨 「미끈한 점액」(공격이 빗나감)·뛰어올라 피함, 리자드맨 척후병 「열 감지」(은신해도 보임),
--   오크 히어로 셋·「영웅의 길」(체력 50% 아래 저항·방어 상승)·「거대화」, 하프 트롤 2.5m·요정 스토킹,
--   카니바로 석궁·투명 지뢰·사냥개 소환·사냥감 끝까지 추적, 드라이어드 「매혹」
--   그 밖의 생김새·수치·패턴은 설계
Monsters.list.Lizardman = {
	name = "리자드맨", kind = "melee", look = "lizard", grade = 8, rank = "normal",
	hp = 380, atk = 20, def = 8, speed = 17,
	scale = 1.25, radius = 1.8, color = Color3.fromRGB(78, 104, 70),
	aggro = 28, leash = 80, attackRange = 7.5, windup = 0.45, cooldown = 1.4, -- 창으로 길게 찌른다(설계)
	exp = 55,
}
Monsters.list.LizardScout = {
	name = "리자드맨 척후병", kind = "archer", look = "lizard", gear = "javelin", grade = 8, rank = "normal",
	hp = 260, atk = 17, def = 5, speed = 18,
	scale = 1.15, radius = 1.6, color = Color3.fromRGB(96, 116, 74),
	aggro = 34, leash = 90, attackRange = 5.5, windup = 0.4, cooldown = 1.3,
	keepAway = 12, shootRange = 32, shootCd = 2.4, projSpeed = 75, -- 투창(설계)
	seeStealth = true, -- 「열 감지」(원작): 은신해도 찾아낸다
	exp = 50,
}
Monsters.list.Frogman = {
	name = "프로그맨", kind = "melee", look = "frog", grade = 8, rank = "normal",
	hp = 300, atk = 18, def = 5, speed = 18,
	scale = 1.15, radius = 1.7, color = Color3.fromRGB(58, 70, 54),
	aggro = 28, leash = 80, attackRange = 6, windup = 0.4, cooldown = 1.3,
	dodge = 0.3, -- 「미끈한 점액」(원작): 공격이 미끄러져 빗나간다
	exp = 50,
}
Monsters.list.FrogShaman = {
	name = "프로그맨 주술사", kind = "archer", look = "frog", gear = "staff", grade = 8, rank = "normal",
	hp = 240, atk = 20, def = 4, speed = 15,
	scale = 1.1, radius = 1.6, color = Color3.fromRGB(70, 62, 78),
	aggro = 30, leash = 80, attackRange = 5, windup = 0.5, cooldown = 1.6,
	keepAway = 14, shootRange = 30, shootCd = 2.8, projSpeed = 55, bolt = Color3.fromRGB(120, 200, 90),
	poison = { dps = 4, dur = 4 }, -- 독 점액 덩이(설계)
	curse = { id = "swamp", every = 3 }, -- 「늪의 저주」(12-10 사용자 선택): 세 번째 점액 덩이마다 저주 흔적(Config/Curses)
	dodge = 0.3,
	exp = 55,
}
Monsters.list.Wormstone = {
	name = "웜스톤", kind = "melee", look = "wormstone", grade = 8, rank = "normal",
	hp = 460, atk = 20, def = 14, speed = 11,
	scale = 1.4, radius = 2.2, color = Color3.fromRGB(120, 140, 156),
	aggro = 24, leash = 70, attackRange = 6.5, windup = 0.6, cooldown = 1.6,
	hitStatus = { slow = { mult = 0.6, dur = 3 } }, hitNote = "저체온증", -- 원작 상태 이상 「저체온증」(효과 수치는 설계)
	exp = 60,
}
Monsters.list.IronFalcon = {
	name = "아이언팔콘", kind = "wolf", look = "falcon", grade = 8, rank = "normal",
	hp = 220, atk = 20, def = 6, speed = 24,
	scale = 1.1, radius = 1.6, color = Color3.fromRGB(110, 114, 122),
	aggro = 40, smell = 0, leash = 100, attackRange = 16, windup = 0.5, cooldown = 2.0,
	lungeSpeed = 72, lungeTime = 0.24, -- 내리꽂기(설계)
	exp = 50,
}
Monsters.list.SteelGuard = {
	name = "강철언덕 수호병", kind = "melee", look = "steelguard", grade = 8, rank = "normal",
	hp = 520, atk = 24, def = 16, speed = 14,
	scale = 1.3, radius = 1.9, color = Color3.fromRGB(92, 98, 110),
	aggro = 26, leash = 70, attackRange = 8, windup = 0.55, cooldown = 1.6,
	frontGuard = 0.5, -- 강철 갑주(설계): 정면 물리 공격 50% 막음
	exp = 65,
}
Monsters.list.Iantro = {
	name = "아이안트로", kind = "melee", look = "iantro", grade = 7, rank = "normal",
	hp = 950, atk = 30, def = 18, speed = 15,
	scale = 1.6, radius = 2.3, color = Color3.fromRGB(84, 80, 78),
	aggro = 28, leash = 80, attackRange = 7.5, windup = 0.55, cooldown = 1.6,
	knockImmune = true, -- 「균형추」(원작): 넉백 면역
	slam = { cd = 9, windup = 1.0, reach = 3, radius = 7, mult = 1.5, knock = 8, stagger = 0.5 }, -- 쇳덩이 주먹 내려찍기(설계)
	exp = 120,
}
Monsters.list.OrcWarrior = {
	name = "오크 전사", kind = "melee", look = "orc", gear = "axe", grade = 8, rank = "normal",
	hp = 600, atk = 26, def = 10, speed = 16,
	scale = 1.45, radius = 2.0, color = Color3.fromRGB(86, 110, 62),
	aggro = 28, leash = 80, attackRange = 7, windup = 0.5, cooldown = 1.5, -- 피지컬이 뛰어나다(원작)
	exp = 65,
}
Monsters.list.OrcArcher = {
	name = "오크 궁수", kind = "archer", look = "orc", gear = "bow", grade = 8, rank = "normal",
	hp = 380, atk = 20, def = 6, speed = 16,
	scale = 1.35, radius = 1.9, color = Color3.fromRGB(92, 112, 70),
	aggro = 32, leash = 90, attackRange = 6, windup = 0.45, cooldown = 1.5,
	keepAway = 14, shootRange = 36, shootCd = 2.4, projSpeed = 80,
	exp = 55,
}
Monsters.list.OrcShaman = {
	name = "오크 주술사", kind = "archer", look = "orc", gear = "staff", grade = 8, rank = "normal",
	hp = 340, atk = 22, def = 5, speed = 14,
	scale = 1.35, radius = 1.9, color = Color3.fromRGB(104, 100, 70),
	aggro = 30, leash = 80, attackRange = 5, windup = 0.5, cooldown = 1.6,
	keepAway = 16, shootRange = 32, shootCd = 3.0, projSpeed = 55, bolt = Color3.fromRGB(230, 110, 50),
	slow = { mult = 0.7, dur = 2 }, -- 주술 불덩이(설계)
	curse = { id = "hexBrand", every = 3 }, -- 「주술 낙인」(12-10 사용자 선택): 세 번째 불덩이마다 저주 흔적(Config/Curses)
	exp = 60,
}
Monsters.list.OrcGreatWarrior = {
	name = "오크 대전사", kind = "melee", look = "orc", gear = "greataxe", grade = 7, rank = "normal",
	hp = 1100, atk = 34, def = 14, speed = 15,
	scale = 1.75, radius = 2.4, color = Color3.fromRGB(74, 96, 54),
	aggro = 28, leash = 80, attackRange = 8, windup = 0.6, cooldown = 1.7,
	slam = { cd = 8, windup = 1.0, reach = 4, radius = 7, mult = 1.6, knock = 9, stagger = 0.5 }, -- 큰 도끼 내려찍기(설계)
	exp = 130,
}
-- 오크 히어로(5등급) 셋 = 고대 영웅 데니쉬·벨타·타루가스(원작 457화). 제단에 대전사의 마석을 바치면 석상에서 깨어난다
local function orcHero(name: string, gear: string, color: Color3)
	return {
		name = name, kind = "melee", look = "orc", gear = gear, hero = true, grade = 5, rank = "normal",
		hp = 2800, atk = 74, def = 22, speed = 16,
		scale = 2.1, radius = 2.9, color = color,
		aggro = 60, leash = 140, homeLeash = true, attackRange = 9, windup = 0.55, cooldown = 1.5,
		slam = { cd = 9, windup = 1.1, reach = 4, radius = 9, mult = 1.6, knock = 12, stagger = 0.6 },
		essenceDrop = 0.03, -- 오크 히어로 정수 3%(12-03 확정: 정예 수준)
		heroPath = 0.35, -- 「영웅의 길」(원작): 체력 50% 아래면 받는 피해 −35%(모든 저항·방어 상승, 수치는 설계)
		giant = 1.3, -- 「거대화」(원작): 체력 50% 아래로 처음 떨어질 때 몸이 1.3배·공격력 1.3배(설계)
		exp = 700,
	}
end
Monsters.list.OrcHeroDanish = orcHero("영웅 데니쉬", "greataxe", Color3.fromRGB(96, 118, 70))
Monsters.list.OrcHeroBelta = orcHero("영웅 벨타", "greatsword", Color3.fromRGB(110, 104, 66))
Monsters.list.OrcHeroTargus = orcHero("영웅 타루가스", "spear", Color3.fromRGB(84, 108, 82))
Monsters.list.HalfTroll = {
	name = "하프 트롤", kind = "melee", look = "halftroll", grade = 7, rank = "normal",
	hp = 1000, atk = 32, def = 12, speed = 16,
	scale = 1.7, radius = 2.4, color = Color3.fromRGB(112, 120, 108),
	aggro = 26, leash = 120, attackRange = 7.5, windup = 0.55, cooldown = 1.6,
	regen = 0.02, regenDelay = 3, -- 트롤 피(설계): 한동안 안 맞으면 아문다
	slam = { cd = 10, windup = 1.0, reach = 3, radius = 7, mult = 1.5, knock = 8, stagger = 0.5 },
	preyRace = "Fairy", -- 요정 무리를 스토킹한다(원작): 요정이 근처에 있으면 그쪽을 노리고, 멀리서도 알아챈다
	exp = 120,
}
Monsters.list.Carnivaro = {
	name = "카니바로", kind = "archer", look = "carnivaro", grade = 7, rank = "normal",
	hp = 900, atk = 30, def = 10, speed = 17,
	scale = 1.3, radius = 1.9, color = Color3.fromRGB(92, 86, 96),
	aggro = 60, leash = 99999, attackRange = 6, windup = 0.45, cooldown = 1.5,
	keepAway = 16, shootRange = 44, shootCd = 2.2, projSpeed = 95, -- 석궁(원작)
	summon = { id = "CarnivaroHound", count = 2, cd = 22, max = 4 }, -- 사냥개 소환(원작)
	mines = { cd = 9, radius = 4.5, mult = 1.8, life = 45 }, -- 투명 지뢰(원작): 다가가면 터진다
	exp = 140,
}
Monsters.list.CarnivaroHound = {
	name = "카니바로의 사냥개", kind = "wolf", look = "hound", grade = 8, rank = "normal",
	hp = 200, atk = 16, def = 4, speed = 24,
	scale = 1.0, radius = 1.5, color = Color3.fromRGB(70, 62, 66),
	aggro = 40, smell = 30, leash = 140, attackRange = 11, windup = 0.4, cooldown = 1.6,
	lungeSpeed = 60, lungeTime = 0.22,
	exp = 12,
}
-- 무명 조각상(원작: 조각 사원의 유일한 몬스터, 7등급, 사람 크기 돌골렘 — 이름·등급·사는 곳만 원작, 나머지는 설계). 모양은 임시(몬스터 3D 때 바꿈)
Monsters.list.NamelessStatue = {
	name = "무명 조각상", kind = "melee", look = "nameless", grade = 7, rank = "normal",
	hp = 1050, atk = 31, def = 20, speed = 13,
	scale = 1.45, radius = 1.9, color = Color3.fromRGB(196, 192, 182),
	aggro = 24, leash = 80, attackRange = 7, windup = 0.6, cooldown = 1.6,
	wakeR = 17, -- 목 부러진 석상들 사이에 석상인 척 서 있다가 이만큼 가까이 오면 깨어난다
	knockImmune = true,
	slam = { cd = 9, windup = 1.0, reach = 3, radius = 6, mult = 1.5, knock = 7, stagger = 0.5 },
	exp = 120,
}
Monsters.list.Dryad = {
	name = "드라이어드", kind = "archer", look = "dryad", grade = 8, rank = "normal",
	hp = 320, atk = 18, def = 6, speed = 14,
	scale = 1.25, radius = 1.7, color = Color3.fromRGB(96, 120, 84),
	aggro = 30, leash = 70, attackRange = 5, windup = 0.5, cooldown = 1.6,
	keepAway = 14, shootRange = 30, shootCd = 2.8, projSpeed = 60, bolt = Color3.fromRGB(150, 210, 120), -- 가시 씨앗(설계)
	charm = { cd = 14, windup = 0.8, range = 26, dur = 2.5 }, -- 「매혹」(원작): 잠깐 홀려 드라이어드 쪽으로 끌려간다
	exp = 70,
}

---------------------------------------------------------------- 4층 천공의 탑 (원작 근거·설계는 Config/Floor4.luau 머리말)
-- 청갑 거신병(6등급): 원작 — 이족 보행, 5m. 3·4층 탐험가들이 5인으로 뭉쳐 잡아야 할 중간 보스 타입, 무력은 5등급보다 낮다.
--   탑에서 드물게 섞여 나온다(12-03 확정). 푸른 갑주·철퇴·무게로 밀어붙이는 패턴은 설계
Monsters.list.BlueGiant = {
	name = "청갑 거신병", kind = "melee", look = "bluegiant", grade = 6, rank = "normal",
	hp = 1900, atk = 40, def = 30, speed = 12,
	scale = 2.9, radius = 3.4, color = Color3.fromRGB(64, 92, 150),
	aggro = 60, leash = 140, attackRange = 10, windup = 0.75, cooldown = 1.9,
	knockImmune = true,
	slam = { cd = 8, windup = 1.2, reach = 3, radius = 10, mult = 1.7, knock = 14, stagger = 0.7 }, -- 철퇴로 바닥 내려찍기(설계)
	exp = 320,
}
-- 트롤(5등급): 원작 — 4m가 넘는 체구, 입 밖으로 거대한 송곳니, 회백색 가죽, 꼽추처럼 굽은 척추와 기형적으로 벌어진 어깨.
--   5등급 중에서도 최상급으로 까다로운 몬스터, 재생의 대명사(심장이나 머리가 터지면 죽는 건 똑같다).
--   탑에선 극악 확률, 5층 포탈 단계의 문지기(12-03 확정). 수치·재생 방식은 설계
Monsters.list.Troll = {
	name = "트롤", kind = "melee", look = "troll", grade = 5, rank = "normal",
	hp = 3600, atk = 80, def = 24, speed = 16,
	scale = 2.6, radius = 3.2, color = Color3.fromRGB(176, 172, 162),
	aggro = 70, leash = 160, attackRange = 9.5, windup = 0.6, cooldown = 1.5,
	knockImmune = true,
	regen = 0.025, regenDelay = 2.5, -- 재생의 대명사: 잠깐만 안 맞아도 아문다
	burstHeal = { below = 0.45, heal = 0.22, cd = 24 }, -- 잘린 자리에서 뼈가 자라고 살이 차오른다(원작 묘사) — 체력이 깎이면 크게 한 번
	slam = { cd = 9, windup = 1.0, reach = 3.5, radius = 9, mult = 1.6, knock = 12, stagger = 0.6 },
	exp = 800,
}
-- 기억의 그림자(인내의 시련, 설계): 원작 — 환각계 시련은 과거에 상처 준 인물이 나와 멘탈을 공격한다.
--   얼굴 없는 검은 사람 꼴. 경험치·정수 없음, 시련이 끝나면 흩어진다
Monsters.list.MemoryShade = {
	name = "기억의 그림자", kind = "melee", look = "shade", grade = 9, rank = "normal",
	hp = 130, atk = 13, def = 2, speed = 15,
	scale = 1.0, radius = 1.4, color = Color3.fromRGB(18, 16, 22),
	aggro = 80, leash = 200, attackRange = 5, windup = 0.45, cooldown = 1.4,
	hitStatus = { slow = { mult = 0.65, dur = 1.5 } }, hitNote = "움츠러듦",
	noLoot = true,
	exp = 0,
}

---------------------------------------------------------------- 4층 히든 필드
-- 라르카즈의 미로(원작): 6등급 바이쿤두스, 5등급 바포메트·아르고스(중간 보스, 상위 변이종), 보스 라르카즈(미노타우로스 상위 변이종)
-- 바이쿤두스: 원작 — 이족보행하는 산양, 뿔까지 2.5m, 초대형 핼버드, '메에엑' 하고 운다. 수치·패턴은 설계
Monsters.list.Baikundus = {
	name = "바이쿤두스", kind = "melee", look = "goat", grade = 6, rank = "normal",
	hp = 1250, atk = 34, def = 18, speed = 16,
	scale = 1.6, radius = 2.0, color = Color3.fromRGB(150, 132, 108),
	aggro = 34, leash = 120, attackRange = 9, windup = 0.55, cooldown = 1.6, -- 긴 핼버드
	slam = { cd = 9, windup = 0.9, reach = 3.2, radius = 6, mult = 1.4, knock = 9, stagger = 0.5 },
	exp = 300,
}
-- 바포메트: 원작 — 바이쿤두스의 상위 변이종, 미로의 마법진으로 소환하는 중간 보스. 잡으면 미궁 전체 지도.
--   검은 털·불붙은 눈·마법진 패턴(바이쿤두스를 부름)은 설계
Monsters.list.Baphomet = {
	name = "바포메트", kind = "melee", look = "goat", goatLord = true, grade = 5, rank = "normal",
	hp = 3000, atk = 74, def = 22, speed = 16,
	scale = 2.2, radius = 2.7, color = Color3.fromRGB(60, 52, 58),
	aggro = 70, leash = 160, homeLeash = true, attackRange = 10, windup = 0.55, cooldown = 1.5,
	knockImmune = true,
	slam = { cd = 8, windup = 1.0, reach = 3.5, radius = 9, mult = 1.6, knock = 12, stagger = 0.6 },
	summon = { id = "Baikundus", count = 1, cd = 22, max = 2 },
	essenceDrop = 0.33, -- 히든 필드 중간 보스(균열 수호자와 같은 33%, 설계)
	exp = 750,
}
-- 아르고스: 원작 — 「미궁의 악마」, 라르카즈의 미로 두 번째 중간 보스(상위 변이종). 잡으면 정수 봉인 스크롤 등 전리품.
--   눈이 몸 곳곳에 달린 악마 모습·눈빛 광선·은신 간파는 설계(이름의 백 개의 눈에서 따옴)
Monsters.list.Argos = {
	name = "미궁의 악마 아르고스", kind = "archer", look = "argos", grade = 5, rank = "normal",
	hp = 2700, atk = 71, def = 20, speed = 15,
	scale = 2.0, radius = 2.5, color = Color3.fromRGB(110, 58, 54),
	aggro = 70, leash = 160, homeLeash = true, attackRange = 8, windup = 0.5, cooldown = 1.5,
	keepAway = 12, shootRange = 40, shootCd = 1.6, projSpeed = 110, bolt = Color3.fromRGB(255, 70, 60),
	seeStealth = true,
	slam = { cd = 10, windup = 1.0, reach = 2, radius = 8, mult = 1.4, knock = 10, stagger = 0.5 },
	essenceDrop = 0.33,
	exp = 750,
}
-- 라르카즈: 원작 — 라르카즈의 미로 보스, 고유 이름을 가진 미노타우로스 상위 변이종, 전투력은 4.5등급 정도.
--   미노타우로스에게 없는 [불타는 가죽]: 거대한 불길이 피부 위를 덮는다. 큰 도끼·돌진 패턴·수치는 설계
Monsters.list.Larkaz = {
	name = "라르카즈", kind = "melee", look = "minotaur", grade = 5, rank = "normal",
	hp = 5200, atk = 93, def = 26, speed = 17,
	scale = 2.5, radius = 3.0, color = Color3.fromRGB(92, 56, 40),
	aggro = 70, leash = 180, homeLeash = true, attackRange = 10, windup = 0.55, cooldown = 1.4,
	knockImmune = true,
	aura = { radius = 4.2, mult = 0.22, element = "fire" }, -- [불타는 가죽](원작)
	slam = { cd = 8, windup = 1.0, reach = 3.5, radius = 10, mult = 1.7, knock = 14, stagger = 0.7 },
	essenceDrop = 0.33,
	exp = 900,
}
-- 뒤집힌 정원(설계 필드)의 주인 정원지기(설계): 탑을 점령했던 마녀 세력(땅을 하늘로 여긴 자들 — 원작)의 정원을 지키는 나무 거인
Monsters.list.Gardener = {
	name = "정원지기", kind = "melee", look = "gardener", grade = 5, rank = "normal",
	hp = 4200, atk = 77, def = 24, speed = 13,
	scale = 2.6, radius = 3.0, color = Color3.fromRGB(96, 80, 60),
	aggro = 70, leash = 160, homeLeash = true, attackRange = 10, windup = 0.65, cooldown = 1.7,
	knockImmune = true,
	regen = 0.01, regenDelay = 4,
	slam = { cd = 8, windup = 1.1, reach = 3, radius = 10, mult = 1.6, knock = 16, stagger = 0.6 }, -- 뿌리로 땅을 쳐 밀어낸다(정원 밖으로 떨어지게)
	summon = { id = "Dryad", count = 2, cd = 20, max = 4 },
	essenceDrop = 0.33,
	exp = 850,
}

---------------------------------------------------------------- 5층 대마경 (원작: 나무위키 설정/미궁·몬스터)
-- 지옥불 협곡: 8등급 불의 망자 · 7등급 밀라로든(희귀종)·레드머드 · 6등급 스톤번 · 5등급 이프리트·헬 프레임
-- 망령의 협곡: 8등급 타락한 피조물 · 6등급 커스스톤 · 5등급 혈원귀·다키리온·소울이터(희귀종, 영혼기병 소환)
-- 이름·등급·필드·이프리트 [불타는 가죽]·밀라로든 거울·소울이터 영혼기병 = 원작. 모습·수치·패턴 = 설계(다른 층 몬스터 모습을 빌려 색·불길로 구분)
-- element: 이 몬스터에게 맞는 피해의 속성(설계) — 지옥불은 화염, 망령은 어둠. [잿불낙인]·[지박령]이 그 내성을 깎는다
Monsters.list.FireDead = {
	name = "불의 망자", kind = "melee", look = "skeleton", gear = "sword", grade = 8, rank = "normal",
	hp = 560, atk = 27, def = 10, speed = 15, element = "fire", flame = 0.8,
	scale = 1.3, radius = 1.7, color = Color3.fromRGB(70, 52, 44),
	aggro = 30, leash = 90, attackRange = 6.5, windup = 0.45, cooldown = 1.4,
	exp = 80,
}
Monsters.list.RedMud = {
	name = "레드머드", kind = "archer", look = "sandman", grade = 7, rank = "normal",
	hp = 820, atk = 30, def = 12, speed = 14, element = "fire",
	scale = 1.5, radius = 2.0, color = Color3.fromRGB(150, 60, 44),
	aggro = 32, leash = 90, attackRange = 6.5, windup = 0.5, cooldown = 1.6,
	keepAway = 12, shootRange = 30, shootCd = 2.4, projSpeed = 64, bolt = Color3.fromRGB(230, 90, 50),
	slow = { mult = 0.7, dur = 1.5 }, -- 끓는 진흙(설계)
	exp = 140,
}
Monsters.list.StoneBurn = {
	name = "스톤번", kind = "golem", look = "golem", grade = 6, rank = "normal",
	hp = 1600, atk = 38, def = 22, speed = 10, element = "fire", flame = 1.2,
	scale = 2.1, radius = 3.0, color = Color3.fromRGB(70, 50, 44),
	aggro = 28, leash = 90, attackRange = 8, windup = 0.6, cooldown = 1.8,
	slam = { cd = 8, windup = 1.0, reach = 3, radius = 8, mult = 1.5, knock = 8, stagger = 0.5 },
	exp = 320,
}
Monsters.list.HellFlame = {
	name = "헬 프레임", kind = "archer", look = "shade", grade = 5, rank = "normal",
	hp = 2300, atk = 71, def = 18, speed = 15, element = "fire", flame = 1.5,
	scale = 1.6, radius = 2.0, color = Color3.fromRGB(120, 40, 20),
	aggro = 36, leash = 110, attackRange = 6, windup = 0.5, cooldown = 1.5,
	keepAway = 16, shootRange = 36, shootCd = 1.8, projSpeed = 80, bolt = Color3.fromRGB(255, 120, 40),
	essenceDrop = 0.06,
	exp = 650,
}
-- 밀라로든(원작 희귀종): 등짝에 거울을 단 아이만 한 다람쥐. 싸우지 않는다(설계). 잡으면 등의 거울이 떨어진다 → 마력을 넣으면 불의 거울
Monsters.list.Milarodon = {
	name = "밀라로든", kind = "critter", look = "squirrel", grade = 7, rank = "normal",
	hp = 700, atk = 0, def = 10, speed = 16,
	scale = 1.3, radius = 1.6, color = Color3.fromRGB(176, 110, 70),
	aggro = 0, leash = 0, attackRange = 0, windup = 1, cooldown = 1,
	exp = 200,
}
-- 이프리트(원작: 온몸이 불로 덮인 짐승, [불타는 가죽]). 지옥불 협곡 가장 깊은 원반의 필드 보스(12-03 확정)
Monsters.list.Ifrit = {
	name = "이프리트", kind = "melee", look = "ifrit", grade = 5, rank = "normal", boss = true,
	hp = 9000, atk = 100, def = 26, speed = 18, element = "fire", flame = 2,
	scale = 2.4, radius = 3.4, color = Color3.fromRGB(110, 40, 24),
	aggro = 60, leash = 150, homeLeash = true, attackRange = 10, windup = 0.55, cooldown = 1.4,
	knockImmune = true,
	aura = { radius = 4.5, mult = 0.22, element = "fire" }, -- [불타는 가죽](원작)
	slam = { cd = 9, windup = 1.0, reach = 4, radius = 11, mult = 1.7, knock = 14, stagger = 0.7 }, -- 덮치기(설계)
	pillars = { cd = 11, windup = 1.4, range = 46, extra = 4, radius = 6, mult = 1.4 }, -- 불기둥(설계)
	essenceDrop = 0.33,
	exp = 1400,
}
Monsters.list.CorruptCreature = {
	name = "타락한 피조물", kind = "melee", look = "ghoul", grade = 8, rank = "normal",
	hp = 600, atk = 28, def = 10, speed = 18, element = "dark",
	scale = 1.4, radius = 2.0, color = Color3.fromRGB(64, 58, 72),
	aggro = 28, leash = 90, attackRange = 6, windup = 0.4, cooldown = 1.3,
	exp = 85,
}
Monsters.list.CurseStone = {
	name = "커스스톤", kind = "golem", look = "golem", grade = 6, rank = "normal",
	hp = 1550, atk = 36, def = 22, speed = 10, element = "dark",
	scale = 2.0, radius = 3.0, color = Color3.fromRGB(70, 56, 92),
	aggro = 26, leash = 90, attackRange = 8, windup = 0.6, cooldown = 1.8,
	hitStatus = { slow = { mult = 0.6, dur = 2.5 } }, hitNote = "저주", -- 저주(설계)
	curse = { id = "stone", chance = 0.3 }, -- 「저주의 돌」(12-10 사용자 선택): 맞으면 30% 저주 흔적(Config/Curses)
	slam = { cd = 9, windup = 1.0, reach = 3, radius = 8, mult = 1.4, knock = 6, stagger = 0.4 },
	exp = 310,
}
Monsters.list.BloodWraith = {
	name = "혈원귀", kind = "melee", look = "banshee", grade = 5, rank = "normal",
	hp = 2100, atk = 68, def = 14, speed = 17, physRes = 0.45, element = "dark",
	scale = 1.5, radius = 2.0, color = Color3.fromRGB(150, 40, 46),
	aggro = 34, leash = 110, attackRange = 8, windup = 0.5, cooldown = 1.5,
	hitStatus = { bleed = { dps = 14, dur = 4 } }, hitNote = "출혈", -- 피를 빠는 원귀(설계)
	essenceDrop = 0.06,
	exp = 620,
}
Monsters.list.Darkirion = {
	name = "다키리온", kind = "melee", look = "steelguard", grade = 5, rank = "normal",
	hp = 2600, atk = 74, def = 26, speed = 15, element = "dark",
	scale = 1.8, radius = 2.4, color = Color3.fromRGB(34, 30, 44),
	aggro = 32, leash = 110, attackRange = 8.5, windup = 0.55, cooldown = 1.5,
	knockImmune = true,
	slam = { cd = 8, windup = 0.9, reach = 3.5, radius = 8, mult = 1.6, knock = 10, stagger = 0.5 },
	essenceDrop = 0.06,
	exp = 680,
}
-- 영혼기병(원작: 소울이터가 소환). 머리 없는 기사 모습은 설계
Monsters.list.SoulRider = {
	name = "영혼기병", kind = "werewolf", look = "dullahan", grade = 6, rank = "normal",
	hp = 1100, atk = 34, def = 14, speed = 18, physRes = 0.4, element = "dark",
	scale = 1.6, radius = 2.2, color = Color3.fromRGB(70, 80, 110),
	aggro = 40, leash = 120, attackRange = 7.5, windup = 0.5, cooldown = 1.5,
	lungeRange = 22, lungeCd = 7, lungeSpeed = 60, lungeTime = 0.3,
	noLoot = true,
	exp = 0,
}
-- 소울이터(원작 희귀종): 6층으로 가려면 꼭 잡아야 한다. 영혼기병을 소환한다. 미궁이 열렸을 때 한 마리만
Monsters.list.SoulEater = {
	name = "소울이터", kind = "melee", look = "deathfiend", grade = 5, rank = "normal", boss = true,
	hp = 8200, atk = 93, def = 26, speed = 13, element = "dark",
	scale = 2.4, radius = 3.2, color = Color3.fromRGB(46, 40, 58),
	aggro = 60, leash = 150, homeLeash = true, attackRange = 10, windup = 0.6, cooldown = 1.6,
	knockImmune = true,
	summon = { id = "SoulRider", count = 2, cd = 20, max = 4 }, -- 영혼기병(원작)
	slam = { cd = 9, windup = 1.0, reach = 3.5, radius = 10, mult = 1.6, knock = 12, stagger = 0.6 },
	-- 정수 없음(원작: 소울이터는 원래 정수를 뱉지 않는다, 12-03 확정)
	exp = 1300,
}

---------------------------------------------------------------- 5층 히든 필드 불의 거울 (원작: 이면세계, 몬스터 이름·등급)
-- 파멸불꽃 요정 · 8등급 그렘린·혼돈충 · 7등급 플레임 울프·헤드헌터 · 6등급 샐러맨더 · 5등급 레드우드 · 베르타스(희귀종)
-- 모습·수치는 설계(원작 정보 없음)
Monsters.list.DoomSprite = {
	name = "파멸불꽃 요정", kind = "archer", look = "dryad", grade = 7, rank = "normal",
	hp = 760, atk = 30, def = 8, speed = 17, element = "fire", flame = 0.6,
	scale = 0.9, radius = 1.4, color = Color3.fromRGB(230, 120, 70),
	aggro = 34, leash = 90, attackRange = 5, windup = 0.5, cooldown = 1.6,
	keepAway = 16, shootRange = 32, shootCd = 2.0, projSpeed = 80, bolt = Color3.fromRGB(255, 90, 40),
	exp = 150,
}
Monsters.list.Gremlin = {
	name = "그렘린", kind = "melee", look = "kobold", grade = 8, rank = "normal",
	hp = 520, atk = 26, def = 8, speed = 19, element = "fire",
	scale = 1.0, radius = 1.4, color = Color3.fromRGB(120, 60, 40),
	aggro = 30, leash = 90, attackRange = 5, windup = 0.35, cooldown = 1.1,
	exp = 75,
}
Monsters.list.ChaosBug = {
	name = "혼돈충", kind = "melee", look = "worm", grade = 8, rank = "normal",
	hp = 580, atk = 27, def = 12, speed = 15, element = "fire",
	scale = 1.1, radius = 1.8, color = Color3.fromRGB(110, 50, 70),
	aggro = 26, leash = 80, attackRange = 6, windup = 0.45, cooldown = 1.4,
	hitStatus = { poison = { dps = 6, dur = 4 } }, hitNote = "독",
	exp = 80,
}
Monsters.list.FlameWolf = {
	name = "플레임 울프", kind = "wolf", grade = 7, rank = "normal",
	hp = 760, atk = 31, def = 10, speed = 23, element = "fire", flame = 0.8,
	scale = 1.4, radius = 2.0, color = Color3.fromRGB(150, 60, 30),
	aggro = 34, smell = 16, leash = 100, attackRange = 12, windup = 0.5, cooldown = 2.0,
	lungeSpeed = 56, lungeTime = 0.26,
	exp = 140,
}
Monsters.list.HeadHunter = {
	name = "헤드헌터", kind = "melee", look = "skeleton", gear = "sword", grade = 7, rank = "normal",
	hp = 840, atk = 33, def = 14, speed = 16, element = "fire", flame = 0.9,
	scale = 1.5, radius = 1.9, color = Color3.fromRGB(56, 40, 36),
	aggro = 32, leash = 100, attackRange = 7, windup = 0.45, cooldown = 1.3,
	exp = 150,
}
Monsters.list.Salamander = {
	name = "샐러맨더", kind = "melee", look = "lizard", grade = 6, rank = "normal",
	hp = 1500, atk = 37, def = 18, speed = 16, element = "fire", flame = 1.1,
	scale = 1.7, radius = 2.2, color = Color3.fromRGB(190, 70, 36),
	aggro = 30, leash = 100, attackRange = 7.5, windup = 0.5, cooldown = 1.5,
	slam = { cd = 9, windup = 0.9, reach = 3, radius = 7, mult = 1.4, knock = 8, stagger = 0.4 },
	exp = 320,
}
Monsters.list.Redwood = {
	name = "레드우드", kind = "melee", look = "gardener", grade = 5, rank = "normal",
	hp = 3200, atk = 74, def = 24, speed = 12, element = "fire",
	scale = 2.2, radius = 2.8, color = Color3.fromRGB(120, 50, 36),
	aggro = 36, leash = 110, homeLeash = true, attackRange = 10, windup = 0.65, cooldown = 1.7,
	knockImmune = true,
	slam = { cd = 8, windup = 1.1, reach = 3, radius = 10, mult = 1.5, knock = 12, stagger = 0.5 }, -- 덩굴 채찍(설계)
	essenceDrop = 0.06,
	exp = 700,
}
Monsters.list.Bertas = {
	name = "베르타스", kind = "melee", look = "ifrit", grade = 5, rank = "normal", boss = true,
	hp = 11000, atk = 106, def = 28, speed = 17, element = "fire", flame = 1.6,
	scale = 2.6, radius = 3.6, color = Color3.fromRGB(60, 30, 30),
	aggro = 60, leash = 150, homeLeash = true, attackRange = 10, windup = 0.55, cooldown = 1.4,
	knockImmune = true,
	slam = { cd = 9, windup = 1.0, reach = 4, radius = 11, mult = 1.7, knock = 14, stagger = 0.7 },
	pillars = { cd = 12, windup = 1.4, range = 46, extra = 5, radius = 6, mult = 1.4 },
	essenceDrop = 0.4,
	exp = 1800,
}

---------------------------------------------------------------- 6층 대해 (원작: 나무위키 설정/미궁·몬스터 — 이름·등급·파루네 섬·웨이브 중간보스·가르벨 증식·소라고동뿔 독액)
-- 모습(다른 층 모습을 빌려 색으로 구분)·수치·패턴은 설계. 12-03 저녁: 3등급 스톰거쉬 = 파루네 네 번째 웨이브 레이드 보스
Monsters.list.Stormgush = { -- 원작: 3등급 스톰거쉬 「바다의 오우거」 — 5m 리자드맨형 갑각 해수종, 뼈 삼지창·긴 꼬리·손톱, 높은 물리 내성·항마력,
	-- 재생력이 엄청 높지만 생명력은 오우거보다 낮다, 7층 클랜 수십 명이 잡는다. 스킬 여덟은 Floor6Service 머리말(이름·효과 원작, 수치·타이밍 설계)
	name = "스톰거쉬", kind = "melee", look = "lizard", grade = 3, rank = "normal", boss = true, raid = true,
	hp = 17000, atk = 284, def = 40, speed = 17, physRes = 0.35, magicRes = 0.3, knockImmune = true, element = "water",
	scale = 2.9, radius = 3.8, color = Color3.fromRGB(40, 86, 96),
	aggro = 70, leash = 170, homeLeash = true, attackRange = 13, windup = 0.6, cooldown = 1.6,
	slam = { cd = 8, windup = 0.9, reach = 5, radius = 13, mult = 1.3, knock = 12, stagger = 0.5 }, -- 삼지창·꼬리 휩쓸기(설계)
	-- [용맥](원작): 땅이 붉게 변하며 대상 아래 표식 → 잠시 뒤 공기 기둥 → 뚫린 자리에서 [소용돌이](맞으면 묶이고 영혼력을 빼앗긴다)
	pillars = { cd = 11, windup = 1.6, range = 70, extra = 2, radius = 8, mult = 1.2, color = Color3.fromRGB(200, 40, 30), element = "wind",
		vortex = { dur = 4, radius = 8, root = 2, drain = 0.03 } },
	-- [폭풍의 눈](원작): 5m 안에 소용돌이가 치며 그 안의 것들을 5초간 빨아들인다
	stormEye = { cd = 16, radius = 15, dur = 5, pull = 5, mult = 0.2 },
	regen = 0.015, regenDelay = 4, -- 재생력이 엄청 높다(원작)
	essenceDrop = 0.05,
	exp = 6000,
}
Monsters.list.Krungbi = { -- 곤충형 마물, 사람 얼굴보다 큰 형체, 활공(원작). 벌레 떼를 소환한다(원작)
	name = "크룽비", kind = "wolf", look = "falcon", grade = 8, rank = "normal",
	hp = 380, atk = 22, def = 6, speed = 22,
	scale = 1.0, radius = 1.5, color = Color3.fromRGB(120, 150, 70),
	aggro = 34, smell = 0, leash = 90, attackRange = 14, windup = 0.45, cooldown = 1.8,
	lungeSpeed = 64, lungeTime = 0.24,
	summon = { id = "BugSwarm", count = 2, cd = 16, max = 3 }, -- 벌레 떼(원작)
	exp = 60,
}
Monsters.list.BugSwarm = { -- 크룽비가 부르는 벌레 떼(설계: 약하고 빠른 소환수, 보상 없음)
	name = "벌레 떼", kind = "melee", look = "rat", grade = 9, rank = "normal",
	hp = 60, atk = 8, def = 0, speed = 24,
	scale = 0.6, radius = 0.9, color = Color3.fromRGB(90, 110, 50),
	aggro = 40, leash = 60, attackRange = 4, windup = 0.25, cooldown = 0.9,
	noLoot = true,
	exp = 0,
}
Monsters.list.Stirep = { -- 9등급(원작: 대형견 크기의 가재 괴물, 파루네 섬). 수치 설계
	name = "스터렙", kind = "melee", look = "crayfish", grade = 9, rank = "normal",
	hp = 150, atk = 12, def = 3, speed = 16,
	scale = 0.9, radius = 1.3, color = Color3.fromRGB(190, 160, 110),
	aggro = 26, leash = 70, attackRange = 5, windup = 0.4, cooldown = 1.3,
	exp = 20,
}
Monsters.list.LanemutWarrior = { -- 6층의 대표적 해양 몬스터(원작)
	name = "라네무트 전사", kind = "melee", look = "frog", grade = 7, rank = "normal",
	hp = 920, atk = 31, def = 12, speed = 17,
	scale = 1.5, radius = 2.0, color = Color3.fromRGB(60, 120, 120),
	aggro = 32, leash = 100, attackRange = 7, windup = 0.45, cooldown = 1.4,
	exp = 150,
}
Monsters.list.ConchHorn = { -- 원거리에서 독액을 내뿜는다(원작)
	name = "소라고동뿔", kind = "archer", look = "wormstone", grade = 7, rank = "normal",
	hp = 780, atk = 28, def = 16, speed = 11,
	scale = 1.4, radius = 2.0, color = Color3.fromRGB(214, 170, 140),
	aggro = 34, leash = 100, attackRange = 6, windup = 0.5, cooldown = 1.6,
	keepAway = 14, shootRange = 32, shootCd = 2.4, projSpeed = 60, bolt = Color3.fromRGB(150, 210, 80),
	poison = { dps = 6, dur = 4 },
	exp = 150,
}
Monsters.list.Garbel = { -- 처치 시 세 번까지 증식한다(원작) → Floor6Service 가 처치될 때 둘로 나눈다
	name = "가르벨", kind = "melee", look = "worm", grade = 7, rank = "normal",
	hp = 700, atk = 29, def = 10, speed = 15,
	scale = 1.3, radius = 1.9, color = Color3.fromRGB(110, 80, 150),
	aggro = 30, leash = 100, attackRange = 6, windup = 0.45, cooldown = 1.4,
	split = 3,
	exp = 90,
}
Monsters.list.Siren = {
	name = "세이렌", kind = "archer", look = "banshee", grade = 5, rank = "normal",
	hp = 2100, atk = 68, def = 14, speed = 15, element = "water",
	scale = 1.4, radius = 1.8, color = Color3.fromRGB(120, 200, 210),
	aggro = 40, leash = 120, attackRange = 6, windup = 0.5, cooldown = 1.6,
	keepAway = 16, shootRange = 34, shootCd = 2.2, projSpeed = 70, bolt = Color3.fromRGB(150, 230, 255),
	charm = { cd = 14, windup = 0.8, range = 26, dur = 2 }, -- 노랫소리로 홀린다(설계)
	essenceDrop = 0.06,
	exp = 620,
}
-- 세이렌 여왕(원작): 첫 번째 웨이브 중간보스, 디버프 주술사 계열 보스, 삼지창이 주무기, '캬아아악' 소리.
--   [바다의 노래](오오라형, 노출 시간에 비례해 능력치 감소) · [소용돌이](맞으면 영혼력을 빼앗긴다) · [충성의 증거](세이렌 소환) — 원작 정수 액티브
Monsters.list.SirenQueen = {
	name = "세이렌 여왕", kind = "archer", look = "banshee", trident = true, grade = 4, rank = "normal", boss = true,
	hp = 14000, atk = 158, def = 28, speed = 15, element = "water",
	scale = 2.4, radius = 3.0, color = Color3.fromRGB(80, 170, 200),
	aggro = 70, leash = 200, attackRange = 8, windup = 0.5, cooldown = 1.4,
	keepAway = 14, shootRange = 40, shootCd = 1.6, projSpeed = 80, bolt = Color3.fromRGB(170, 240, 255),
	soulDrain = 0.08, -- [소용돌이]: 맞으면 영혼력 최대치의 8%를 빼앗긴다(수치 설계)
	song = { radius = 22, per = 0.06, floor = 0.45 }, -- [바다의 노래]: 곁에 오래 있을수록 느려진다(수치 설계)
	summon = { id = "Siren", count = 1, cd = 24, max = 2 }, -- [충성의 증거]
	knockImmune = true,
	essenceDrop = 0.33,
	exp = 2400,
}
Monsters.list.GuanoSerpent = { -- 두 번째 웨이브 중간보스(원작, 4등급)
	name = "구아노 씨 서펜트", kind = "melee", look = "deathworm", grade = 4, rank = "normal", boss = true,
	hp = 16000, atk = 171, def = 30, speed = 14, element = "water",
	scale = 1.6, radius = 3.6, color = Color3.fromRGB(70, 110, 100),
	aggro = 70, leash = 200, attackRange = 11, windup = 0.6, cooldown = 1.5,
	slam = { cd = 8, windup = 1.1, reach = 4, radius = 12, mult = 1.6, knock = 16, stagger = 0.7 },
	knockImmune = true,
	essenceDrop = 0.33,
	exp = 2600,
}
Monsters.list.Elfrot = { -- 4등급(원작 이름·등급만). 세 번째 웨이브 중간보스는 설계
	name = "엘프로트", kind = "melee", look = "bluegiant", grade = 4, rank = "normal", boss = true,
	hp = 15000, atk = 166, def = 32, speed = 13,
	scale = 2.6, radius = 3.4, color = Color3.fromRGB(80, 120, 90),
	aggro = 70, leash = 200, attackRange = 11, windup = 0.6, cooldown = 1.6,
	slam = { cd = 9, windup = 1.0, reach = 4, radius = 11, mult = 1.7, knock = 14, stagger = 0.7 },
	knockImmune = true,
	essenceDrop = 0.33,
	exp = 2500,
}

---------------------------------------------------------------- 6층 히든 필드 아틀란테 (원작: 지저섬, 몬스터 이름·등급, 해신석 특성)
-- 원작: 미정 나가쿨로스 · 6등급 해저 수호병 · 5등급 해신석·라비토르 · 4등급 머멀 제사장·리우모비딕 · 3등급 심해 거인
-- 12-03 저녁: 심해 거인(알 앞 레이드 보스, 심장 약점), 나가쿨로스·리우모비딕(원작 정보 없음 → 4등급 설계). 모습·수치·패턴 설계
Monsters.list.DeepGiant = { -- 원작: 3등급 심해 거인 — 아틀란테 푸른 알에 다가서면 나온다, [칼날 급류]·[생명의 근원](심장에 비축한 생명력으로 회복,
	-- 그만큼 심장 방어도가 낮아진다), 약점은 심장. 9층에선 군집(DeepGiantSwarm). 패턴·수치 설계
	name = "심해 거인", kind = "melee", look = "bluegiant", grade = 3, rank = "normal", boss = true, raid = true,
	hp = 22700, atk = 284, def = 37, speed = 13, physRes = 0.3, knockImmune = true, element = "water",
	scale = 3.2, radius = 4.2, color = Color3.fromRGB(46, 96, 140),
	aggro = 80, leash = 120, homeLeash = true, attackRange = 14, windup = 0.7, cooldown = 1.8,
	slam = { cd = 9, windup = 1.0, reach = 5, radius = 14, mult = 1.3, knock = 14, stagger = 0.6 },
	essenceDrop = 0.05,
	exp = 6000,
}
Monsters.list.DeepGiantHeart = { -- 설계: 심해 거인의 심장(약점, 거인을 따라다니는 표적) — 부수면 [생명의 근원]을 못 쓰고 받는 피해 +50%
	name = "거인의 심장", kind = "melee", look = "circle", grade = 9, rank = "device", static = true, noLoot = true,
	hp = 6000, atk = 0, def = 60, speed = 0, knockImmune = true,
	scale = 0.9, radius = 2.4, color = Color3.fromRGB(90, 200, 255),
	aggro = 0, leash = 0, attackRange = 0, windup = 1, cooldown = 1,
	exp = 0,
}
Monsters.list.DeepGiantSwarm = { -- 원작: 9층에서는 잡몹처럼 군집을 이룬 채 다니고 약점(심장)이 드러나지 않은 상태 → 9층 일반 3등급
	name = "심해 거인", kind = "melee", look = "bluegiant", grade = 3, rank = "normal",
	hp = 7100, atk = 210, def = 37, speed = 13, physRes = 0.3, knockImmune = true, element = "water",
	scale = 2.4, radius = 3.2, color = Color3.fromRGB(46, 96, 140),
	aggro = 44, leash = 130, attackRange = 11, windup = 0.65, cooldown = 1.8,
	slam = { cd = 10, windup = 1.0, reach = 4, radius = 10, mult = 1.2, knock = 10, stagger = 0.5 },
	essenceDrop = 0.05,
	exp = 3000,
}
Monsters.list.NagaColossus = { -- 원작: 이름만(등급 미정) → 설계: 4등급 거대 나가, 삼지창 투척·물의 장막
	name = "나가쿨로스", kind = "archer", look = "imugi", grade = 4, rank = "normal", boss = true,
	hp = 15000, atk = 162, def = 30, speed = 15, element = "water", knockImmune = true,
	scale = 1.7, radius = 3.0, color = Color3.fromRGB(70, 120, 110),
	aggro = 60, leash = 150, homeLeash = true, attackRange = 10, windup = 0.55, cooldown = 1.6,
	keepAway = 12, shootRange = 46, shootCd = 2.2, projSpeed = 85, bolt = Color3.fromRGB(150, 230, 220),
	pillars = { cd = 13, windup = 1.3, range = 46, extra = 2, radius = 6, mult = 1.1, color = Color3.fromRGB(90, 200, 220), element = "water" },
	essenceDrop = 0.33,
	exp = 2600,
}
Monsters.list.RiuMobydick = { -- 원작: 4등급(이름만) → 설계: 아틀란테 바닥을 헤엄치는 흰 고래, 돌진·물기둥
	name = "리우모비딕", kind = "werewolf", look = "worm", grade = 4, rank = "normal", boss = true,
	hp = 16000, atk = 162, def = 34, speed = 18, element = "water", knockImmune = true, physRes = 0.2,
	scale = 2.4, radius = 4.0, color = Color3.fromRGB(226, 232, 236),
	aggro = 60, leash = 170, homeLeash = true, attackRange = 12, windup = 0.6, cooldown = 1.8,
	lungeRange = 40, lungeCd = 7, lungeSpeed = 90, lungeTime = 0.45, -- 물기둥은 Floor6Hidden(설계)
	essenceDrop = 0.33,
	exp = 2600,
}
---------------------------------------------------------------- 6층 해골섬 카타코마 · 히든 필드 「종말의 기억」 (원작 근거·설계는 Config/Floor6.luau DOOM 머리말)
Monsters.list.SkullKing = { -- 원작: 해골섬 카타코마 보스방의 우두머리 해골왕, 3등급 불사종·상위 변이종, 생명력 = 영혼 구슬
	-- 80·60·40·20%마다 [광역 저주]·[잡몹 소환]·[즉사기]·[영혼 흡수](무적 회복기) → 마지막 광폭기 [영원한 해방] — 이름·순서 원작, 수치·타이밍 설계(Floor6Doom)
	name = "해골왕", kind = "melee", look = "skeleton", grade = 3, rank = "normal", boss = true, raid = true,
	hp = 22700, atk = 284, def = 40, speed = 15, knockImmune = true, element = "dark", magicRes = 0.2,
	scale = 3.0, radius = 3.6, color = Color3.fromRGB(214, 206, 180),
	aggro = 60, leash = 120, homeLeash = true, attackRange = 12, windup = 0.6, cooldown = 1.6,
	slam = { cd = 9, windup = 1.0, reach = 5, radius = 12, mult = 1.2, knock = 10, stagger = 0.5 },
	essenceDrop = 0.05,
	exp = 6000,
}
Monsters.list.DoomZealot = { -- 원작: 종말섬 잡몹 「광신도 수문장」(이름만) → 불붙은 철퇴를 든 광신도(설계)
	name = "광신도 수문장", kind = "melee", look = "cultist", grade = 4, rank = "normal",
	hp = 4900, atk = 124, def = 32, speed = 14, element = "fire",
	scale = 1.8, radius = 2.2, color = Color3.fromRGB(120, 40, 30),
	aggro = 34, leash = 110, attackRange = 8, windup = 0.55, cooldown = 1.5,
	slam = { cd = 10, windup = 1.0, reach = 3, radius = 8, mult = 1.4, knock = 8, stagger = 0.4 },
	hitStatus = { bleed = { dps = 20, dur = 3 } }, hitNote = "불탄 상처",
	exp = 1400,
}
Monsters.list.DoomMemory = { -- 원작: 종말섬 잡몹 「섬뜩한 기억」(이름만) → 불타 죽은 자들의 기억이 뭉친 영체(설계)
	name = "섬뜩한 기억", kind = "wolf", look = "shade", grade = 4, rank = "normal",
	hp = 4000, atk = 118, def = 18, speed = 20, physRes = 0.4, element = "dark",
	scale = 1.4, radius = 1.8, color = Color3.fromRGB(200, 120, 90),
	aggro = 36, smell = 16, leash = 120, attackRange = 9, windup = 0.4, cooldown = 1.6,
	lungeSpeed = 60, lungeTime = 0.24,
	hitStatus = { fear = 0.8 }, hitNote = "공포",
	exp = 1400,
}
Monsters.list.CharmFlower = { -- 원작: 종말섬 잡몹 「매료꽃」(이름만) → 꽃가루로 홀려 끌어들이는 거대한 꽃(설계, 드라이어드 「매혹」 규칙)
	name = "매료꽃", kind = "archer", look = "dryad", grade = 4, rank = "normal",
	hp = 4200, atk = 112, def = 24, speed = 8, element = "earth",
	scale = 1.9, radius = 2.2, color = Color3.fromRGB(230, 110, 160),
	aggro = 34, leash = 80, attackRange = 6, windup = 0.5, cooldown = 1.6,
	keepAway = 14, shootRange = 32, shootCd = 2.6, projSpeed = 60, bolt = Color3.fromRGB(255, 160, 200),
	charm = { cd = 12, windup = 0.8, range = 26, dur = 2.5 },
	exp = 1400,
}
Monsters.list.MirrorHound = { -- 원작: 종말섬 잡몹 「거울 사냥개」(이름만) → 몸이 거울 비늘로 덮인 사냥개, 떼로 덮친다(설계)
	name = "거울 사냥개", kind = "wolf", look = "hound", grade = 4, rank = "normal",
	hp = 4300, atk = 120, def = 26, speed = 22, element = "frost",
	scale = 1.5, radius = 1.9, color = Color3.fromRGB(196, 214, 226),
	aggro = 38, smell = 20, leash = 130, attackRange = 9, windup = 0.35, cooldown = 1.4,
	lungeSpeed = 70, lungeTime = 0.26,
	exp = 1400,
}
Monsters.list.SnigturaArta = { -- 원작: 아르타 비밀기지의 1등급 스닉투라 레이드 — 영혼력이 거의 봉인되는 필드 효과로 2등급 최상위권 난이도
	-- → 수치는 2등급 보스 기준(10100×3.2 · 350×1.35), 패턴은 10층 스닉투라와 같은 스크립트(Floor6Doom)
	name = "스닉투라", kind = "melee", look = "imugi", grade = 1, rank = "normal", boss = true, raid = true,
	hp = 32300, atk = 472, def = 45, speed = 15, knockImmune = true, element = "poison", poisonImmune = true,
	scale = 3.4, radius = 5.0, color = Color3.fromRGB(40, 70, 40),
	aggro = 80, leash = 120, homeLeash = true, attackRange = 15, windup = 0.7, cooldown = 1.8,
	slam = { cd = 9, windup = 1.0, reach = 5, radius = 15, mult = 1.0, knock = 14, stagger = 0.6 },
	hitStatus = { poison = { dps = 70, dur = 5 } }, hitNote = "만독지체",
	essenceDrop = 0.1,
	exp = 28000,
}
Monsters.list.DoomBeast = { -- 원작: 무등급 특수 보스 「짐승」 — 종말섬 중심부, 섬의 마물을 처리할수록 권능이 약해진다, 경험치·마석 없음
	-- 마녀가 근원의 힘을 지키려 순례자를 개조해 만든 마물(아르타의 말). 정수 = 빙결검사의 핵심 정수 → 모습·수치·패턴 설계(Floor6Doom)
	name = "짐승", kind = "melee", look = "chimera", grade = 2, rank = "normal", boss = true, raid = true, noManastone = true,
	hp = 32300, atk = 420, def = 48, speed = 17, knockImmune = true, element = "frost",
	scale = 3.6, radius = 5.0, color = Color3.fromRGB(70, 90, 120),
	aggro = 80, leash = 160, homeLeash = true, attackRange = 15, windup = 0.6, cooldown = 1.6,
	slam = { cd = 8, windup = 0.9, reach = 6, radius = 14, mult = 1.3, knock = 14, stagger = 0.6 },
	essenceDrop = 0.25,
	exp = 0,
}
Monsters.list.SeabedGuard = {
	name = "해저 수호병", kind = "melee", look = "steelguard", grade = 6, rank = "normal",
	hp = 1500, atk = 37, def = 22, speed = 14, element = "water",
	scale = 1.7, radius = 2.2, color = Color3.fromRGB(60, 100, 120),
	aggro = 30, leash = 100, attackRange = 8, windup = 0.55, cooldown = 1.6,
	slam = { cd = 9, windup = 1.0, reach = 3, radius = 7, mult = 1.4, knock = 8, stagger = 0.4 },
	exp = 320,
}
Monsters.list.SeaGodStone = { -- 해신석(원작): 높은 수준의 물리 내성, 느리지만 강력한 원거리 한 방, 움직이지 못하는 타워형
	name = "해신석", kind = "deathworm", look = "megalith", grade = 5, rank = "normal",
	hp = 2600, atk = 93, def = 30, speed = 0, physRes = 0.6, element = "water",
	scale = 2.0, radius = 2.6, color = Color3.fromRGB(70, 110, 140),
	aggro = 60, leash = 80, attackRange = 8, windup = 0.8, cooldown = 2.2,
	shootRange = 60, shootCd = 4.5, projSpeed = 60, bolt = Color3.fromRGB(120, 220, 255),
	essenceDrop = 0.06,
	exp = 650,
}
Monsters.list.Rabitor = { -- 5등급(원작 이름·등급만)
	name = "라비토르", kind = "wolf", look = "chimera", grade = 5, rank = "normal",
	hp = 2300, atk = 71, def = 18, speed = 21, element = "water",
	scale = 1.7, radius = 2.4, color = Color3.fromRGB(70, 130, 130),
	aggro = 38, smell = 16, leash = 110, attackRange = 12, windup = 0.5, cooldown = 1.9,
	lungeSpeed = 60, lungeTime = 0.28, lungeStun = 0.8,
	essenceDrop = 0.06,
	exp = 640,
}
Monsters.list.MermalPriest = { -- 4등급(원작 이름·등급만). 아틀란테 사원 앞을 지키는 주술사(설계)
	name = "머멀 제사장", kind = "archer", look = "frog", gear = "staff", grade = 4, rank = "normal", boss = true,
	hp = 13000, atk = 153, def = 26, speed = 14, element = "water",
	scale = 2.2, radius = 2.8, color = Color3.fromRGB(50, 110, 130),
	aggro = 60, leash = 160, homeLeash = true, attackRange = 7, windup = 0.5, cooldown = 1.5,
	keepAway = 14, shootRange = 40, shootCd = 1.8, projSpeed = 75, bolt = Color3.fromRGB(90, 200, 255),
	summon = { id = "SeabedGuard", count = 2, cd = 22, max = 3 },
	knockImmune = true,
	essenceDrop = 0.33,
	exp = 2400,
}

---------------------------------------------------------------- 7층 암흑대륙 (원작 근거·설계 구분은 Config/Floor7.luau 머리말)
-- 원작: 이름·등급·필드(원귀의 협곡·판텔리온·회색 벌판·용의 산맥), 협곡 망령·고스티즈 같은 영체, 기가울프·마공학 골렘·비행 기계(판텔리온),
--   놋쇠 처형자 민첩, 바이테리온 야수종·물리 내성 매우 높음·[물어뜯기], 벨라리오스 이무기 모습(정수: [탐욕의 비늘]·[재해]·[용의 보주]·[파쇄]·
--   [물결유영]·[죽음의 숨결], 항마력이 어느 몬스터보다 높다)
--   ※ 12-03 저녁 바로잡음: [용맥]·[소용돌이]·[폭풍의 눈]·높은 재생력은 스톰거쉬 것이었다 → 스톰거쉬로 옮기고 벨라리오스는 정수 스킬로 다시 짬
-- 모습(다른 층 모습을 빌려 색으로 구분)·수치·패턴은 설계. 수치는 등급 기준표(Monsters.GRADE)를 따른다
-- 원귀의 협곡(언데드·영체: 어둠)
Monsters.list.Deadburn = { -- 7등급(원작 이름만): 불에 그을린 시체(설계)
	name = "데드번", kind = "melee", look = "ghoul", grade = 7, rank = "normal",
	hp = 880, atk = 31, def = 12, speed = 17, element = "dark",
	scale = 1.2, radius = 1.9, color = Color3.fromRGB(58, 50, 46),
	aggro = 26, leash = 100, attackRange = 6, windup = 0.45, cooldown = 1.4,
	exp = 150,
}
Monsters.list.CanyonWraith = { -- 7등급(원작 이름만): 안개 속을 떠도는 망령, 물리로 잡기 어렵다(설계)
	name = "협곡 망령", kind = "archer", look = "banshee", grade = 7, rank = "normal",
	hp = 700, atk = 30, def = 6, speed = 16, physRes = 0.5, element = "dark",
	scale = 1.2, radius = 1.7, color = Color3.fromRGB(110, 118, 140),
	aggro = 30, leash = 110, attackRange = 6, windup = 0.5, cooldown = 1.6,
	keepAway = 14, shootRange = 30, shootCd = 2.4, projSpeed = 60, bolt = Color3.fromRGB(140, 110, 200),
	exp = 150,
}
Monsters.list.DeadEye = { -- 6등급(원작 이름만): 외눈이 붉게 빛나는 해골 저격수(설계)
	name = "데드아이", kind = "archer", look = "skeleton", grade = 6, rank = "normal",
	hp = 1200, atk = 40, def = 14, speed = 14, element = "dark",
	scale = 1.3, radius = 1.7, color = Color3.fromRGB(190, 180, 160),
	aggro = 40, leash = 120, attackRange = 6, windup = 0.6, cooldown = 1.8,
	keepAway = 20, shootRange = 46, shootCd = 2.8, projSpeed = 110, bolt = Color3.fromRGB(255, 70, 60),
	exp = 320,
}
Monsters.list.ToothSkeleton = { -- 6등급(원작 이름만): 이빨이 큰 해골, 물어뜯어 출혈(설계)
	name = "티쓰 스켈레톤", kind = "melee", look = "skeleton", grade = 6, rank = "normal",
	hp = 1700, atk = 38, def = 24, speed = 15, element = "dark",
	scale = 1.5, radius = 2.0, color = Color3.fromRGB(206, 196, 176),
	aggro = 28, leash = 110, attackRange = 7, windup = 0.45, cooldown = 1.4,
	hitStatus = { bleed = { dps = 8, dur = 4 } }, hitNote = "출혈",
	exp = 320,
}
Monsters.list.Ghosties = { -- 6등급(원작 이름만): 떼 지어 덮치는 작은 유령(설계)
	name = "고스티즈", kind = "wolf", look = "shade", grade = 6, rank = "normal",
	hp = 1000, atk = 35, def = 8, speed = 22, physRes = 0.5, element = "dark",
	scale = 1.0, radius = 1.6, color = Color3.fromRGB(150, 160, 190),
	aggro = 34, smell = 16, leash = 120, attackRange = 10, windup = 0.35, cooldown = 1.6,
	lungeSpeed = 60, lungeTime = 0.24,
	exp = 320,
}
Monsters.list.CliffGhoul = { -- 미정(원작 이름만) → 설계 6등급: 절벽에 매달려 있다가 셋이 함께 덮친다
	name = "절벽귀", kind = "ghoul", look = "ghoul", grade = 6, rank = "normal",
	hp = 1500, atk = 38, def = 18, speed = 19, element = "dark",
	scale = 1.4, radius = 2.0, color = Color3.fromRGB(70, 74, 80),
	aggro = 13, leash = 90, attackRange = 6, windup = 0.4, cooldown = 1.4,
	exp = 320,
}
Monsters.list.MalderElephant = { -- 5등급(원작 이름만): 거대한 코끼리 짐승, 들이받기(설계)
	name = "말더 엘펀트", kind = "werewolf", look = "bear", grade = 5, rank = "normal",
	hp = 3800, atk = 76, def = 30, speed = 15, knockImmune = true,
	scale = 2.4, radius = 3.2, color = Color3.fromRGB(96, 92, 96),
	aggro = 30, leash = 110, attackRange = 9, windup = 0.6, cooldown = 1.7,
	lungeRange = 24, lungeCd = 9, lungeSpeed = 50, lungeTime = 0.42,
	essenceDrop = 0.06,
	exp = 700,
}
Monsters.list.SkeletonMermaidQueen = { -- 미정(원작 이름만) → 설계 5등급: 검은 바다 기슭, 해골 인어 여왕이 티쓰 스켈레톤을 부른다
	name = "스켈레톤 머메이드 퀸", kind = "archer", look = "banshee", grade = 5, rank = "normal",
	hp = 3400, atk = 74, def = 20, speed = 13, element = "dark",
	scale = 1.8, radius = 2.2, color = Color3.fromRGB(214, 206, 190),
	aggro = 40, leash = 90, homeLeash = true, attackRange = 6, windup = 0.5, cooldown = 1.6,
	keepAway = 16, shootRange = 36, shootCd = 2.0, projSpeed = 70, bolt = Color3.fromRGB(90, 200, 170),
	summon = { id = "ToothSkeleton", count = 2, cd = 20, max = 4 },
	essenceDrop = 0.06,
	exp = 780,
}
-- 판텔리온 유적지(기계 — 원작: 강철 몸의 개조형 야수·거대한 마공학 골렘·드론처럼 나는 기계, 기계 마물 사이에 섞인 도펠르)
Monsters.list.GigaWolf = { -- 6등급(원작 이름·필드). 강철로 개조한 늑대(원작 묘사 '개조형 야수')
	name = "기가울프", kind = "wolf", grade = 6, rank = "normal",
	hp = 1500, atk = 38, def = 26, speed = 23, physRes = 0.2,
	scale = 1.6, radius = 2.2, color = Color3.fromRGB(120, 128, 140),
	aggro = 30, smell = 16, leash = 120, attackRange = 11, windup = 0.4, cooldown = 1.7,
	lungeSpeed = 62, lungeTime = 0.26,
	exp = 320,
}
Monsters.list.IronWing = { -- 설계 이름 「철익」 5등급(원작 묘사: 드론처럼 날아다니는 기계형 비행 몬스터)
	name = "철익", kind = "archer", look = "falcon", grade = 5, rank = "normal",
	hp = 2200, atk = 70, def = 20, speed = 20,
	scale = 1.5, radius = 2.0, color = Color3.fromRGB(150, 150, 160),
	aggro = 40, leash = 120, attackRange = 6, windup = 0.45, cooldown = 1.6,
	keepAway = 18, shootRange = 38, shootCd = 2.0, projSpeed = 90, bolt = Color3.fromRGB(255, 170, 80),
	essenceDrop = 0.06,
	exp = 680,
}
Monsters.list.Doppelr = { -- 5등급(설계 등급, 원작: 이종족을 빼닮은 마물, 판텔리온 기계 마물 사이에 섞여 나온다)
	name = "도펠르", kind = "melee", look = "orc", grade = 5, rank = "normal",
	hp = 2800, atk = 74, def = 24, speed = 17,
	scale = 1.5, radius = 2.0, color = Color3.fromRGB(150, 160, 176),
	aggro = 30, leash = 110, attackRange = 7.5, windup = 0.5, cooldown = 1.5,
	slam = { cd = 9, windup = 0.9, reach = 3, radius = 8, mult = 1.5, knock = 8, stagger = 0.4 },
	essenceDrop = 0.06,
	exp = 680,
}
Monsters.list.ArcaneGolem = { -- 설계 이름 「마공학 골렘」 4등급(원작 묘사: 거대한 마공학 골렘)
	name = "마공학 골렘", kind = "golem", look = "golem", grade = 4, rank = "normal",
	hp = 6000, atk = 120, def = 40, speed = 10, physRes = 0.3, knockImmune = true,
	scale = 2.6, radius = 3.4, color = Color3.fromRGB(150, 110, 70),
	aggro = 30, leash = 90, attackRange = 9, windup = 0.7, cooldown = 2.0,
	suppress = { cd = 12, windup = 0.8, range = 20, dur = 4 },
	slam = { cd = 8, windup = 1.1, reach = 3, radius = 11, mult = 1.5, knock = 10, stagger = 0.5 },
	essenceDrop = 0.06,
	exp = 1400,
}
-- 회색 벌판 웨이브(원작 이름·등급)
Monsters.list.VoidAnt = {
	name = "공허 개미", kind = "wolf", look = "crayfish", grade = 6, rank = "normal",
	hp = 1200, atk = 36, def = 18, speed = 21,
	scale = 1.2, radius = 1.8, color = Color3.fromRGB(70, 50, 96),
	aggro = 40, smell = 20, leash = 140, attackRange = 9, windup = 0.35, cooldown = 1.5,
	lungeSpeed = 55, lungeTime = 0.22,
	exp = 320,
}
Monsters.list.Helgum = {
	name = "헬구움", kind = "melee", look = "worm", grade = 6, rank = "normal",
	hp = 1800, atk = 38, def = 16, speed = 13,
	scale = 1.5, radius = 2.2, color = Color3.fromRGB(120, 60, 50),
	aggro = 40, leash = 140, attackRange = 7, windup = 0.5, cooldown = 1.6,
	hitStatus = { poison = { dps = 8, dur = 4 } }, hitNote = "중독",
	exp = 320,
}
Monsters.list.Mainum = {
	name = "마이눔", kind = "melee", look = "halftroll", grade = 5, rank = "normal",
	hp = 3200, atk = 76, def = 26, speed = 15,
	scale = 1.8, radius = 2.4, color = Color3.fromRGB(96, 100, 104),
	aggro = 40, leash = 140, attackRange = 8, windup = 0.55, cooldown = 1.6,
	slam = { cd = 9, windup = 1.0, reach = 3, radius = 9, mult = 1.5, knock = 9, stagger = 0.5 },
	essenceDrop = 0.06,
	exp = 700,
}
Monsters.list.Zambet = {
	name = "잠베트", kind = "archer", look = "lizard", grade = 5, rank = "normal",
	hp = 2400, atk = 72, def = 20, speed = 16,
	scale = 1.4, radius = 1.9, color = Color3.fromRGB(150, 140, 80),
	aggro = 40, leash = 140, attackRange = 6, windup = 0.45, cooldown = 1.5,
	keepAway = 14, shootRange = 30, shootCd = 2.2, projSpeed = 65, bolt = Color3.fromRGB(150, 220, 80),
	poison = { dps = 10, dur = 3 },
	essenceDrop = 0.06,
	exp = 680,
}
Monsters.list.BrassExecutioner = { -- 4등급(원작: 민첩한 몸놀림으로 창을 피한다)
	name = "놋쇠 처형자", kind = "melee", look = "steelguard", grade = 4, rank = "normal",
	hp = 4700, atk = 125, def = 34, speed = 20,
	scale = 1.7, radius = 2.2, color = Color3.fromRGB(176, 140, 70),
	aggro = 40, leash = 140, attackRange = 8, windup = 0.45, cooldown = 1.4,
	dodge = 0.2, -- 민첩(원작) → 20% 확률로 피한다(설계 수치)
	slam = { cd = 8, windup = 0.9, reach = 3.5, radius = 8, mult = 1.6, knock = 9, stagger = 0.5 },
	essenceDrop = 0.06,
	exp = 1400,
}
Monsters.list.DarkCrystal = {
	name = "다크 크리스탈", kind = "archer", look = "megalith", grade = 4, rank = "normal",
	hp = 5200, atk = 118, def = 40, speed = 9, physRes = 0.3,
	scale = 1.8, radius = 2.4, color = Color3.fromRGB(70, 40, 110),
	aggro = 44, leash = 140, attackRange = 6, windup = 0.6, cooldown = 1.8,
	keepAway = 0, shootRange = 40, shootCd = 2.4, projSpeed = 80, bolt = Color3.fromRGB(170, 90, 255),
	essenceDrop = 0.06,
	exp = 1400,
}
Monsters.list.Karpa = {
	name = "카르파", kind = "werewolf", look = "tiger", grade = 4, rank = "normal",
	hp = 4500, atk = 120, def = 28, speed = 21,
	scale = 1.8, radius = 2.4, color = Color3.fromRGB(96, 110, 90),
	aggro = 44, leash = 140, attackRange = 7.5, windup = 0.4, cooldown = 1.2,
	lungeRange = 20, lungeCd = 7, lungeSpeed = 60, lungeTime = 0.3, bleed = { dps = 16, dur = 4 },
	essenceDrop = 0.06,
	exp = 1400,
}
-- 3등급 레이드(12-03 확정): 근처 인원수만큼 체력이 늘어난다(raid). 체력은 한 사람 몫 = 3등급 기준 × 보스 배수
Monsters.list.Byterion = { -- 회색 벌판 희귀(원작): 야수종, 약점 속성 없음, 물리 내성 매우 높음, [물어뜯기]
	name = "바이테리온", kind = "werewolf", look = "chimera", grade = 3, rank = "normal", boss = true, raid = true,
	hp = 22700, atk = 284, def = 37, speed = 20, physRes = 0.6, knockImmune = true,
	scale = 2.6, radius = 3.4, color = Color3.fromRGB(110, 110, 116),
	aggro = 60, leash = 180, attackRange = 9, windup = 0.5, cooldown = 1.5,
	lungeRange = 24, lungeCd = 8, lungeSpeed = 60, lungeTime = 0.35, bleed = { dps = 30, dur = 4 },
	essenceDrop = 0.05, -- 원작: 3등급 중에는 드롭률 5%인 몬스터도 있다
	exp = 6000,
}
Monsters.list.Belarios = { -- 용의 산맥(원작): 동양계 용·이무기 모습, 3등급. 항마력이 어느 몬스터보다 높다(원작 정수 설명) → 마법 피해 −50%(설계)
	-- 패턴(이름 원작, 효과 수치 설계): [재해]·[파쇄]·[용의 보주]·[죽음의 숨결]·[탐욕의 비늘] — Floor7Service 가 돌린다
	name = "벨라리오스", kind = "melee", look = "imugi", grade = 3, rank = "normal", boss = true, raid = true,
	hp = 22700, atk = 284, def = 37, speed = 14, knockImmune = true, magicRes = 0.5, element = "wind",
	scale = 2.4, radius = 3.6, color = Color3.fromRGB(46, 90, 86),
	aggro = 60, leash = 170, homeLeash = true, attackRange = 13, windup = 0.7, cooldown = 1.8,
	slam = { cd = 8, windup = 1.0, reach = 5, radius = 14, mult = 1.4, knock = 14, stagger = 0.6 }, -- 꼬리 휩쓸기(설계)
	essenceDrop = 0.05,
	exp = 6000,
}
---------------------------------------------------------------- 7층 3등급 레이드 보스 (12-03 저녁 추가 — 7층의 3등급은 근처 인원수만큼 체력이 느는 레이드)
Monsters.list.UndyingBayon = { -- 원작: 바이욘은 '불멸의 땅'에 나온다(가끔 9층 옛바위 초원). 인간형 소형 불사종, 정수를 써서 싸우고 개체마다 조합이 다르며
	-- 공통으로 [초월]을 쓴다 → 설계: 나올 때마다 정수 패턴 셋을 무작위로 갖고, 20초마다 [초월]로 다음 패턴 1.5배
	name = "바이욘", kind = "werewolf", look = "skeleton", grade = 3, rank = "normal", boss = true, raid = true,
	hp = 22700, atk = 284, def = 38, speed = 19, element = "dark",
	scale = 1.4, radius = 1.8, color = Color3.fromRGB(200, 186, 150),
	aggro = 60, leash = 150, homeLeash = true, attackRange = 8, windup = 0.45, cooldown = 1.3,
	lungeRange = 24, lungeCd = 7, lungeSpeed = 70, lungeTime = 0.3,
	essenceDrop = 0.05,
	exp = 6000,
}
Monsters.list.BoneDragonianLord = { -- 원작: 3등급 본 드래고니안은 7층 암흑대륙(용의 심처) → 7층 레이드 보스판(네크로폴리스 균열의 것은 일반)
	name = "본 드래고니안", kind = "melee", look = "lizard", grade = 3, rank = "normal", boss = true, raid = true,
	hp = 22700, atk = 284, def = 40, speed = 16, physRes = 0.3, element = "dark", knockImmune = true,
	scale = 2.4, radius = 3.2, color = Color3.fromRGB(214, 206, 186),
	aggro = 60, leash = 160, homeLeash = true, attackRange = 11, windup = 0.55, cooldown = 1.6,
	slam = { cd = 8, windup = 1.0, reach = 4, radius = 11, mult = 1.4, knock = 12, stagger = 0.5 },
	pillars = { cd = 13, windup = 1.4, range = 50, extra = 3, radius = 7, mult = 1.2, color = Color3.fromRGB(214, 206, 186), element = "dark" }, -- 뼈 창(설계)
	essenceDrop = 0.05,
	exp = 6000,
}
Monsters.list.RisenExplorer = { -- 원작: 불멸의 땅 [불멸의 속삭임] — 죽은 탐험가가 언데드로 되살아나 동료를 공격한다 → 설계: 그 자리에 「되살아난 탐험가」
	name = "되살아난 탐험가", kind = "melee", look = "skeleton", grade = 4, rank = "normal", noLoot = true,
	hp = 4700, atk = 120, def = 30, speed = 18, element = "dark",
	scale = 1.15, radius = 1.6, color = Color3.fromRGB(120, 150, 130),
	aggro = 60, leash = 140, attackRange = 7, windup = 0.45, cooldown = 1.3,
	exp = 0,
}
Monsters.list.StoneWinter = { -- 원작: 3등급 스톤윈터(아이스록 평야), 「초대형」으로 분류 → 모습·패턴 설계: 얼음 바위 거인, 눈사태·빙벽
	name = "스톤윈터", kind = "melee", look = "golem", grade = 3, rank = "normal", boss = true, raid = true,
	hp = 22700, atk = 284, def = 44, speed = 10, physRes = 0.4, knockImmune = true, element = "frost",
	scale = 4.2, radius = 5.6, color = Color3.fromRGB(150, 176, 196),
	aggro = 70, leash = 160, homeLeash = true, attackRange = 16, windup = 0.9, cooldown = 2.2,
	slam = { cd = 8, windup = 1.2, reach = 6, radius = 18, mult = 1.5, knock = 18, stagger = 0.8 },
	pillars = { cd = 12, windup = 1.6, range = 70, extra = 4, radius = 9, mult = 1.2, color = Color3.fromRGB(200, 230, 255), element = "frost" }, -- 눈사태 바위(설계)
	essenceDrop = 0.05,
	exp = 6000,
}
Monsters.list.FrostGuardian = { -- 원작: 3등급 프로스트 가디언(아이스록 평야, 이름만) → 설계: 얼음 갑주 수호자, 서리 방패·빙결 창
	name = "프로스트 가디언", kind = "melee", look = "steelguard", grade = 3, rank = "normal", boss = true, raid = true,
	hp = 22700, atk = 284, def = 44, speed = 14, physRes = 0.3, knockImmune = true, element = "frost", frontGuard = 0.5,
	scale = 2.6, radius = 3.0, color = Color3.fromRGB(160, 210, 240),
	aggro = 60, leash = 150, homeLeash = true, attackRange = 11, windup = 0.6, cooldown = 1.6,
	slam = { cd = 9, windup = 1.0, reach = 4, radius = 10, mult = 1.4, knock = 12, stagger = 0.6 },
	essenceDrop = 0.05,
	exp = 6000,
}
Monsters.list.GlacierGiant = { -- 원작: 3등급 빙하 거인(아이스록 평야, 이름만) → 설계: 얼음 거인, 빙하 던지기·한파
	name = "빙하 거인", kind = "melee", look = "bluegiant", grade = 3, rank = "normal", boss = true, raid = true,
	hp = 22700, atk = 284, def = 40, speed = 13, physRes = 0.25, knockImmune = true, element = "frost",
	scale = 3.4, radius = 4.4, color = Color3.fromRGB(190, 226, 246),
	aggro = 70, leash = 160, homeLeash = true, attackRange = 14, windup = 0.7, cooldown = 1.8,
	slam = { cd = 9, windup = 1.0, reach = 5, radius = 14, mult = 1.3, knock = 14, stagger = 0.6 }, -- 빙하 던지기·한파는 Floor7Service(설계)
	essenceDrop = 0.05,
	exp = 6000,
}
Monsters.list.Meran = { -- 원작: 3등급 메르안(아이스록에서만 출현 — 얼음 동굴, 이름만) → 설계: 동굴에 사는 얼음 비룡, 서리 숨결·고드름 비
	name = "메르안", kind = "werewolf", look = "wyvern", grade = 3, rank = "normal", boss = true, raid = true,
	hp = 22700, atk = 284, def = 38, speed = 18, knockImmune = true, element = "frost",
	scale = 2.6, radius = 3.4, color = Color3.fromRGB(176, 214, 240),
	aggro = 50, leash = 110, homeLeash = true, attackRange = 11, windup = 0.55, cooldown = 1.6,
	lungeRange = 30, lungeCd = 8, lungeSpeed = 80, lungeTime = 0.35,
	pillars = { cd = 12, windup = 1.3, range = 50, extra = 3, radius = 6, mult = 1.1, color = Color3.fromRGB(180, 230, 255), element = "frost" }, -- 고드름 비(설계)
	essenceDrop = 0.05,
	exp = 6000,
}
---------------------------------------------------------------- 7층 아이스록 (냉기: 아이스록에선 냉기 내성 −100)
Monsters.list.FrozenSoul = { -- 6등급(원작 이름만): 얼어붙은 혼령(설계)
	name = "얼어붙은 영혼", kind = "archer", look = "shade", grade = 6, rank = "normal",
	hp = 1300, atk = 37, def = 10, speed = 15, physRes = 0.5, element = "frost",
	scale = 1.2, radius = 1.7, color = Color3.fromRGB(170, 210, 240),
	aggro = 34, leash = 120, attackRange = 6, windup = 0.5, cooldown = 1.6,
	keepAway = 14, shootRange = 30, shootCd = 2.2, projSpeed = 60, bolt = Color3.fromRGB(180, 230, 255),
	slow = { mult = 0.7, dur = 1.5 },
	exp = 320,
}
Monsters.list.FrostfireTurtle = { -- 미정(원작: 고위 거북형 야수종) → 설계 5등급
	name = "서리불꽃 거북", kind = "melee", look = "turtle", grade = 5, rank = "normal",
	hp = 4200, atk = 72, def = 38, speed = 9, element = "frost", knockImmune = true,
	scale = 2.2, radius = 3.2, color = Color3.fromRGB(80, 110, 130),
	aggro = 26, leash = 100, attackRange = 8, windup = 0.7, cooldown = 1.9,
	slam = { cd = 9, windup = 1.1, reach = 3, radius = 10, mult = 1.5, knock = 10, stagger = 0.5 },
	essenceDrop = 0.06,
	exp = 720,
}
Monsters.list.TaintedSnowSpirit = { -- 4등급(원작 이름만): 더럽혀진 눈의 정령(설계)
	name = "오염된 눈의 정령", kind = "archer", look = "shade", grade = 4, rank = "normal",
	hp = 4000, atk = 118, def = 20, speed = 15, physRes = 0.4, element = "frost",
	scale = 1.6, radius = 2.0, color = Color3.fromRGB(190, 170, 210),
	aggro = 40, leash = 120, attackRange = 6, windup = 0.5, cooldown = 1.6,
	keepAway = 16, shootRange = 36, shootCd = 2.0, projSpeed = 70, bolt = Color3.fromRGB(200, 170, 255),
	slow = { mult = 0.6, dur = 2 },
	essenceDrop = 0.06,
	exp = 1400,
}
Monsters.list.Lich = { -- 4등급(원작 이름만): 얼어붙은 영혼을 부리는 리치(설계)
	name = "리치", kind = "archer", look = "skeleton", grade = 4, rank = "normal",
	hp = 4500, atk = 122, def = 24, speed = 13, element = "frost",
	scale = 1.5, radius = 1.9, color = Color3.fromRGB(70, 80, 110),
	aggro = 42, leash = 120, attackRange = 6, windup = 0.55, cooldown = 1.7,
	keepAway = 18, shootRange = 40, shootCd = 2.2, projSpeed = 75, bolt = Color3.fromRGB(140, 220, 255),
	summon = { id = "FrozenSoul", count = 2, cd = 22, max = 4 },
	essenceDrop = 0.06,
	exp = 1400,
}
Monsters.list.FrozenWebter = { -- 5등급(원작 이름만): 얼음 거미줄을 쏘는 동굴 벌레(설계)
	name = "프로즌 웹터", kind = "archer", look = "crayfish", grade = 5, rank = "normal",
	hp = 2600, atk = 70, def = 22, speed = 14, element = "frost",
	scale = 1.4, radius = 1.9, color = Color3.fromRGB(200, 226, 240),
	aggro = 30, leash = 90, attackRange = 6, windup = 0.45, cooldown = 1.5,
	keepAway = 10, shootRange = 28, shootCd = 2.4, projSpeed = 55, bolt = Color3.fromRGB(230, 240, 255),
	slow = { mult = 0.5, dur = 2.5 }, -- 얼음 거미줄(설계)
	essenceDrop = 0.06,
	exp = 680,
}
Monsters.list.FrostfireGoblin = { -- 5등급(원작 이름만): 푸른 서리불꽃을 던지는 고블린 변이(설계)
	name = "서리불꽃 고블린", kind = "goblin", grade = 5, rank = "normal",
	hp = 2200, atk = 72, def = 18, speed = 16, element = "frost",
	scale = 1.3, radius = 1.7, color = Color3.fromRGB(90, 140, 190),
	aggro = 30, leash = 90, attackRange = 5.5, windup = 0.35, cooldown = 1.3,
	keepAway = 9, throwRange = 26, throwCd = 2.2, projSpeed = 60, throwMult = 0.8,
	essenceDrop = 0.06,
	exp = 680,
}
Monsters.list.UnmeltingCocoon = { -- 4등급(원작 이름만): 움직이지 않는 얼음 고치, 웹터가 깨어 나온다(설계)
	name = "녹지 않는 고치", kind = "deathworm", look = "megalith", grade = 4, rank = "normal",
	hp = 5600, atk = 110, def = 40, speed = 0, physRes = 0.3, element = "frost",
	scale = 1.7, radius = 2.4, color = Color3.fromRGB(220, 236, 246),
	aggro = 34, leash = 60, attackRange = 7, windup = 0.7, cooldown = 2.0,
	shootRange = 36, shootCd = 3.0, projSpeed = 55, bolt = Color3.fromRGB(220, 240, 255), slow = { mult = 0.6, dur = 2 },
	summon = { id = "FrozenWebter", count = 1, cd = 24, max = 3 },
	essenceDrop = 0.06,
	exp = 1400,
}
Monsters.list.BlueFlameBird = { -- 미정(원작: 빙하의 눈에서 잡힌 나는 몬스터 「청염조」) → 설계 5등급
	name = "청염조", kind = "wolf", look = "falcon", grade = 5, rank = "normal",
	hp = 2200, atk = 72, def = 14, speed = 22, element = "fire",
	scale = 1.6, radius = 2.0, color = Color3.fromRGB(70, 140, 230),
	aggro = 44, smell = 18, leash = 140, attackRange = 12, windup = 0.4, cooldown = 1.8,
	lungeSpeed = 70, lungeTime = 0.26,
	essenceDrop = 0.06,
	exp = 680,
}

---------------------------------------------------------------- 8층 균열 (8층 균열 = 9층 난이도: 3·4등급 일반 + 2·1등급 수호자, Config/Rifts.luau)
-- rank = "guardian": 균열 수호자(정수 33% 무지개, 경험치 표 ×10, 처치 보너스는 RiftService). static = true: 움직이지 않는 장치(제단·마법진)
-- 빛의 도시 칼헤움
Monsters.list.LightSpirit = { -- 원작: 밀라옐 [강림]으로 불러들이는 빛의 정령 → 등급·패턴 설계 4등급
	name = "빛의 정령", kind = "archer", look = "shade", grade = 4, rank = "normal",
	hp = 3800, atk = 116, def = 24, speed = 16, physRes = 0.3, element = "holy",
	scale = 1.3, radius = 1.7, color = Color3.fromRGB(255, 236, 170),
	aggro = 44, leash = 140, attackRange = 6, windup = 0.5, cooldown = 1.6,
	keepAway = 16, shootRange = 38, shootCd = 2.0, projSpeed = 80, bolt = Color3.fromRGB(255, 230, 140),
	essenceDrop = 0.06,
	exp = 1400,
}
Monsters.list.GuardianAngel = { -- 원작: 8층 균열에서 밀라옐 곁의 수호천사 → 등급·패턴 설계 3등급
	name = "수호천사", kind = "melee", look = "angel", grade = 3, rank = "normal",
	hp = 7600, atk = 205, def = 40, speed = 17, element = "holy",
	scale = 1.5, radius = 2.0, color = Color3.fromRGB(236, 232, 220),
	aggro = 44, leash = 140, attackRange = 9, windup = 0.55, cooldown = 1.7,
	slam = { cd = 9, windup = 0.9, reach = 3, radius = 9, mult = 1.4, knock = 10, stagger = 0.5 }, -- 빛의 창 내려찍기(설계)
	essenceDrop = 0.05,
	exp = 2800,
}
Monsters.list.SkyCircle = { -- 원작: 밀라옐 곁의 천공 마법진 → 설계: 서 있는 동안 밀라옐이 받는 피해 −40%
	name = "천공 마법진", kind = "melee", look = "circle", grade = 9, rank = "device", static = true, noLoot = true,
	hp = 9000, atk = 0, def = 40, speed = 0, knockImmune = true,
	scale = 1, radius = 4, color = Color3.fromRGB(255, 220, 120),
	aggro = 0, leash = 0, attackRange = 0, windup = 1, cooldown = 1,
	exp = 0,
}
Monsters.list.Milayel = { -- 원작: 「천계의 창지기 밀라옐」 2등급 타이타누스종, 8층 균열 빛의 도시 칼헤움 마지막 보스방
	-- 패턴(원작): 1페이즈 [재귀] / 2페이즈 [빛의 가호]+[혜성분열] / 3페이즈 광폭화 [강림] — RiftService가 페이즈를 돌린다
	name = "천계의 창지기 밀라옐", kind = "melee", look = "angel", grade = 2, rank = "guardian", boss = true, raid = true,
	hp = 32300, atk = 470, def = 45, speed = 15, knockImmune = true, element = "holy",
	scale = 2.6, radius = 3.2, color = Color3.fromRGB(240, 234, 214),
	aggro = 70, leash = 200, homeLeash = true, attackRange = 13, windup = 0.6, cooldown = 1.8,
	slam = { cd = 10, windup = 1.0, reach = 5, radius = 13, mult = 1.3, knock = 12, stagger = 0.5 }, -- 창 휘두르기(설계)
	exp = 28000,
}
-- 적룡의 심처 (사방이 불에 타오르는 균열)
Monsters.list.Drake = { -- 설계 4등급: 적룡의 권속(불타는 동굴·용암 강)
	name = "드레이크", kind = "werewolf", look = "wyvern", grade = 4, rank = "normal",
	hp = 4800, atk = 124, def = 30, speed = 19, element = "fire", flame = 0.7,
	scale = 1.5, radius = 2.4, color = Color3.fromRGB(170, 60, 40),
	aggro = 42, leash = 140, attackRange = 8, windup = 0.45, cooldown = 1.6,
	lungeRange = 24, lungeCd = 7, lungeSpeed = 60, lungeTime = 0.3,
	essenceDrop = 0.06,
	exp = 1400,
}
Monsters.list.LavaGiant = { -- 원작: 4등급 용암거인(적룡의 심처 3챕터 흑색 대리석 통로) → 패턴 설계
	name = "용암거인", kind = "melee", look = "bluegiant", grade = 4, rank = "normal",
	hp = 6200, atk = 130, def = 34, speed = 11, knockImmune = true, element = "fire", flame = 1.4,
	scale = 1.8, radius = 2.8, color = Color3.fromRGB(110, 44, 30),
	aggro = 36, leash = 120, attackRange = 9, windup = 0.7, cooldown = 1.9,
	slam = { cd = 8, windup = 1.1, reach = 3, radius = 10, mult = 1.5, knock = 12, stagger = 0.6 },
	aura = { radius = 4, mult = 0.12, element = "fire" }, -- 몸의 열기(설계)
	essenceDrop = 0.06,
	exp = 1600,
}
Monsters.list.RedDragon = { -- 원작: 1등급 레드 드래곤, 8층 균열 적룡의 심처 4챕터 수호자. 드래곤 공통 스킬 전부, 브레스 [붉은 숨결](웬만해선 즉사기)
	name = "레드 드래곤", kind = "melee", look = "dragon", grade = 1, rank = "guardian", boss = true, raid = true,
	hp = 44800, atk = 850, def = 54, speed = 14, knockImmune = true, element = "fire", flame = 1.6,
	scale = 3.0, radius = 5.0, color = Color3.fromRGB(170, 34, 28),
	aggro = 80, leash = 220, homeLeash = true, attackRange = 15, windup = 0.8, cooldown = 2.0,
	slam = { cd = 9, windup = 1.1, reach = 4, radius = 15, mult = 1.1, knock = 16, stagger = 0.7 }, -- 꼬리 휩쓸기(설계)
	aura = { radius = 4, mult = 0.08, element = "fire" }, -- 불타는 비늘(설계)
	exp = 56000,
}
-- 네크로폴리스 (99% 불사종)
Monsters.list.BoneDragonian = { -- 원작: 3등급 본 드래고니안(7층) → 불사종으로 네크로폴리스에(설계 배치), 패턴 설계
	name = "본 드래고니안", kind = "melee", look = "lizard", grade = 3, rank = "normal",
	hp = 7400, atk = 214, def = 40, speed = 16, physRes = 0.3, element = "dark",
	scale = 1.7, radius = 2.4, color = Color3.fromRGB(214, 206, 186),
	aggro = 40, leash = 130, attackRange = 9, windup = 0.55, cooldown = 1.7,
	slam = { cd = 9, windup = 1.0, reach = 3, radius = 9, mult = 1.4, knock = 10, stagger = 0.5 },
	essenceDrop = 0.05,
	exp = 2800,
}
Monsters.list.WraithKnight = { -- 설계 3등급: 망령 기사(머리 없는 기사)
	name = "망령 기사", kind = "melee", look = "dullahan", grade = 3, rank = "normal",
	hp = 7000, atk = 220, def = 42, speed = 17, element = "dark",
	scale = 1.5, radius = 2.0, color = Color3.fromRGB(70, 90, 84),
	aggro = 42, leash = 130, attackRange = 9, windup = 0.5, cooldown = 1.6,
	hitStatus = { slow = { mult = 0.7, dur = 1.5 } }, hitNote = "망령의 냉기",
	essenceDrop = 0.05,
	exp = 2800,
}
Monsters.list.EbilusAltar = { -- 원작 정수 액티브 [이교 제단]: 단 한 번 제단을 만들고 그 위에서 최대 3번 부활 → 부수기 전엔 이블루스가 되살아난다
	name = "이교 제단", kind = "melee", look = "altar", grade = 9, rank = "device", static = true, noLoot = true,
	hp = 10000, atk = 0, def = 45, speed = 0, knockImmune = true,
	scale = 1, radius = 3.5, color = Color3.fromRGB(60, 50, 64),
	aggro = 0, leash = 0, attackRange = 0, windup = 1, cooldown = 1,
	exp = 0,
}
Monsters.list.Ebilus = { -- 원작: 2등급 이블루스, 8층 균열 수호자 중 하나(어느 균열인지 미상 → 네크로폴리스 배정, 설계)
	name = "이블루스", kind = "archer", look = "cultist", grade = 2, rank = "guardian", boss = true, raid = true,
	hp = 32300, atk = 460, def = 45, speed = 14, element = "dark",
	scale = 2.2, radius = 2.8, color = Color3.fromRGB(44, 40, 54),
	aggro = 70, leash = 200, homeLeash = true, attackRange = 8, windup = 0.6, cooldown = 1.8,
	keepAway = 14, shootRange = 44, shootCd = 2.0, projSpeed = 80, bolt = Color3.fromRGB(120, 230, 160),
	pillars = { cd = 12, windup = 1.5, range = 60, extra = 3, radius = 7, mult = 1.1, color = Color3.fromRGB(90, 200, 140), element = "dark" }, -- 저주 기둥(설계)
	summon = { id = "WraithKnight", count = 1, cd = 30, max = 2 },
	exp = 28000,
}
-- 왕의 둥지 (와이번이나 새대가리 등 비행 몬스터)
Monsters.list.Wyvern = { -- 원작 이름: 와이번(왕의 둥지) → 등급·패턴 설계 4등급
	name = "와이번", kind = "werewolf", look = "wyvern", grade = 4, rank = "normal",
	hp = 4600, atk = 122, def = 28, speed = 21,
	scale = 1.6, radius = 2.4, color = Color3.fromRGB(90, 110, 70),
	aggro = 46, leash = 150, attackRange = 8, windup = 0.45, cooldown = 1.6,
	lungeRange = 28, lungeCd = 7, lungeSpeed = 70, lungeTime = 0.3,
	hitStatus = { poison = { dps = 18, dur = 4 } }, hitNote = "독침", -- 꼬리 독침(설계)
	essenceDrop = 0.06,
	exp = 1400,
}
Monsters.list.Inmyeonjo = { -- 원작(겜바바 아카이브 몬스터 도감): 인면조 2등급 필드 보스, 사람 얼굴의 새 → 왕의 둥지 「둥지 언덕」 중간 보스(12-04 확정), 수치·패턴 설계(2등급 ×1.8)
	name = "인면조", kind = "archer", look = "falcon", grade = 2, rank = "normal", boss = true,
	hp = 18200, atk = 350, def = 45, speed = 18, knockImmune = true,
	scale = 2.4, radius = 2.8, color = Color3.fromRGB(200, 176, 150),
	aggro = 46, leash = 150, attackRange = 6, windup = 0.5, cooldown = 1.6,
	keepAway = 18, shootRange = 36, shootCd = 2.1, projSpeed = 75, bolt = Color3.fromRGB(230, 210, 180),
	slow = { mult = 0.7, dur = 1.5 }, -- 괴성(설계)
	essenceDrop = 0.05,
	exp = 14000,
}
Monsters.list.WyvernLord = { -- 설계: 왕의 둥지 수호자 「와이번 로드」 2등급(원작은 수호자 미상)
	name = "와이번 로드", kind = "werewolf", look = "wyvern", grade = 2, rank = "guardian", boss = true, raid = true,
	hp = 32300, atk = 470, def = 45, speed = 20, knockImmune = true,
	scale = 3.0, radius = 4.4, color = Color3.fromRGB(70, 92, 60),
	aggro = 80, leash = 220, homeLeash = true, attackRange = 12, windup = 0.55, cooldown = 1.7,
	lungeRange = 44, lungeCd = 9, lungeSpeed = 80, lungeTime = 0.4,
	hitStatus = { poison = { dps = 55, dur = 5 } }, hitNote = "왕의 독침",
	stormEye = { cd = 20, radius = 24, dur = 4, pull = 4, mult = 0.18 }, -- 날갯짓 돌풍(설계)
	summon = { id = "Wyvern", count = 2, cd = 26, max = 3 },
	exp = 28000,
}
-- 서리군주의 궁전
Monsters.list.FrostKnight = { -- 설계 3등급: 서리 기사(궁전 수비병)
	name = "서리 기사", kind = "melee", look = "steelguard", grade = 3, rank = "normal",
	hp = 7400, atk = 210, def = 44, speed = 15, element = "frost",
	scale = 1.6, radius = 2.2, color = Color3.fromRGB(150, 196, 226),
	aggro = 40, leash = 130, attackRange = 9, windup = 0.55, cooldown = 1.7,
	slam = { cd = 9, windup = 1.0, reach = 3, radius = 9, mult = 1.3, knock = 8, stagger = 0.5 },
	hitStatus = { slow = { mult = 0.7, dur = 1.5 } }, hitNote = "서리",
	essenceDrop = 0.05,
	exp = 2800,
}
Monsters.list.FrostLord = { -- 원작 이름: 서리군주(8층 균열 서리군주의 궁전, 정수 있음) → 등급(2)·패턴 설계
	name = "서리군주", kind = "archer", look = "frostlord", grade = 2, rank = "guardian", boss = true, raid = true,
	hp = 32300, atk = 460, def = 45, speed = 13, knockImmune = true, element = "frost",
	scale = 2.4, radius = 3.0, color = Color3.fromRGB(170, 210, 236),
	aggro = 70, leash = 200, homeLeash = true, attackRange = 9, windup = 0.6, cooldown = 1.8,
	keepAway = 12, shootRange = 44, shootCd = 2.2, projSpeed = 80, bolt = Color3.fromRGB(170, 230, 255),
	slow = { mult = 0.6, dur = 2 },
	pillars = { cd = 11, windup = 1.4, range = 60, extra = 4, radius = 7, mult = 1.2, color = Color3.fromRGB(170, 230, 255), element = "frost" }, -- 얼음 창(설계)
	stormEye = { cd = 20, radius = 24, dur = 5, pull = 3, mult = 0.2 }, -- 눈보라(설계)
	summon = { id = "FrostKnight", count = 1, cd = 28, max = 2 },
	exp = 28000,
}

---------------------------------------------------------------- 10층 심연 (Config/Floor10.luau 머리말) — 1등급이 보통 몬스터
Monsters.list.Gilthigos = { -- 원작: 1등급 길티고스(악마종, 날개 달린 돼지 새끼, 같은 마물을 먹는다, 공격력은 2등급을 넘지만 맷집이 아주 약한 유리대포)
	name = "길티고스", demon = true, kind = "werewolf", look = "piglet", grade = 1, rank = "normal", -- demon: 악마종(크라울의 악마분쇄기 +30%)
	hp = 9000, atk = 780, def = 40, speed = 23, element = "dark",
	scale = 1.8, radius = 2.4, color = Color3.fromRGB(150, 90, 100),
	aggro = 50, leash = 160, attackRange = 9, windup = 0.35, cooldown = 1.1,
	lungeRange = 32, lungeCd = 5, lungeSpeed = 95, lungeTime = 0.3,
	essenceDrop = 0.06,
	exp = 30000,
}
Monsters.list.Kryptid = { -- 원작: 1등급 크립티드([타락의 전조]) → 모습·패턴 설계
	name = "크립티드", kind = "archer", look = "shade", grade = 1, rank = "normal",
	hp = 14000, atk = 630, def = 54, speed = 16, element = "dark", physRes = 0.25,
	scale = 2.6, radius = 2.6, color = Color3.fromRGB(26, 20, 36),
	aggro = 54, leash = 160, attackRange = 8, windup = 0.5, cooldown = 1.6,
	keepAway = 18, shootRange = 44, shootCd = 2.0, projSpeed = 90, bolt = Color3.fromRGB(150, 80, 200),
	essenceDrop = 0.06,
	exp = 30000,
}
Monsters.list.Snigtura = { -- 원작: 1등급 스닉투라(종말의 뱀) [만독지체]·[회광반조]·[멸망의 씨앗]·[치명적인 중독]·[형태 변환] → 수치·타이밍 설계
	name = "스닉투라", kind = "melee", look = "imugi", grade = 1, rank = "normal", boss = true, raid = true,
	hp = 44800, atk = 850, def = 54, speed = 15, knockImmune = true, element = "poison", poisonImmune = true,
	scale = 3.4, radius = 5.0, color = Color3.fromRGB(40, 70, 40),
	aggro = 80, leash = 180, homeLeash = true, attackRange = 15, windup = 0.7, cooldown = 1.8,
	slam = { cd = 9, windup = 1.0, reach = 5, radius = 15, mult = 1.0, knock = 14, stagger = 0.6 },
	hitStatus = { poison = { dps = 120, dur = 5 } }, hitNote = "만독지체", -- 체액에 최상급 독(원작)
	essenceDrop = 0.2,
	exp = 90000,
}
Monsters.list.Noctar = { -- 기획서 설계: 10층 계층군주 「녹타르」(오리지널, 원작 군주는 넣지 않음 12-02 결정) — 이걸 잡으면 심연의 문이 열린다(12-03 결정)
	name = "녹타르", kind = "melee", look = "cultist", grade = 1, rank = "normal", boss = true, raid = true, lord = true,
	hp = 80000, atk = 1000, def = 60, speed = 16, knockImmune = true, element = "dark", physRes = 0.2,
	scale = 3.2, radius = 4.6, color = Color3.fromRGB(46, 30, 66),
	aggro = 90, leash = 120, homeLeash = true, attackRange = 15, windup = 0.7, cooldown = 1.7,
	slam = { cd = 10, windup = 1.0, reach = 5, radius = 15, mult = 1.1, knock = 16, stagger = 0.6 },
	pillars = { cd = 14, windup = 1.3, range = 60, extra = 4, radius = 8, mult = 1.0, color = Color3.fromRGB(150, 80, 220), element = "dark" },
	essenceDrop = 0.1, -- 기획서: 일반 10%
	exp = 150000,
}
Monsters.list.NoctarShade = { -- 설계: 녹타르 [그림자 분신]
	name = "녹타르의 그림자", kind = "melee", look = "cultist", grade = 2, rank = "normal", noLoot = true,
	hp = 6000, atk = 350, def = 30, speed = 19, element = "dark",
	scale = 2.0, radius = 2.4, color = Color3.fromRGB(20, 14, 30),
	aggro = 80, leash = 120, attackRange = 9, windup = 0.5, cooldown = 1.4,
	exp = 0,
}
---------------------------------------------------------------- 9층 히든 필드 이터널 홀·원시 정령의 땅 (Config/Floor9.luau 머리말)
Monsters.list.PrimalEarth = { -- 원작: 1등급 원시 정령(이터널 홀, 타입마다), 이능 [토성체] → 대지 타입·모습·패턴 설계
	name = "대지의 원시 정령", kind = "melee", look = "golem", grade = 1, rank = "normal", boss = true, raid = true,
	hp = 44800, atk = 850, def = 60, speed = 12, knockImmune = true, element = "earth", physRes = 0.2,
	scale = 3.2, radius = 4.8, color = Color3.fromRGB(150, 120, 80),
	aggro = 70, leash = 160, homeLeash = true, attackRange = 15, windup = 0.9, cooldown = 2.0,
	slam = { cd = 9, windup = 1.1, reach = 5, radius = 15, mult = 1.1, knock = 16, stagger = 0.7 },
	pillars = { cd = 13, windup = 1.3, range = 60, extra = 4, radius = 8, mult = 1.0, color = Color3.fromRGB(170, 130, 80), element = "earth" },
	essenceDrop = 0.2,
	exp = 56000,
}
Monsters.list.PrimalWater = { -- 원작: 1등급 원시 정령 → 물 타입(설계)
	name = "물의 원시 정령", kind = "melee", look = "imugi", grade = 1, rank = "normal", boss = true, raid = true,
	hp = 44800, atk = 850, def = 54, speed = 16, knockImmune = true, element = "water",
	scale = 3.0, radius = 4.6, color = Color3.fromRGB(80, 140, 220),
	aggro = 70, leash = 160, homeLeash = true, attackRange = 15, windup = 0.7, cooldown = 1.9,
	slam = { cd = 9, windup = 1.0, reach = 5, radius = 15, mult = 1.0, knock = 14, stagger = 0.6 },
	pillars = { cd = 11, windup = 1.3, range = 70, extra = 4, radius = 8, mult = 1.0, color = Color3.fromRGB(120, 170, 255), element = "water" },
	hitStatus = { slow = { mult = 0.6, dur = 2 } }, hitNote = "물살",
	essenceDrop = 0.2,
	exp = 56000,
}
Monsters.list.PrimalFire = { -- 원작: 1등급 원시 정령 → 화염 타입(화염 지대는 원작, 모습·패턴 설계)
	name = "화염의 원시 정령", kind = "melee", look = "ifrit", grade = 1, rank = "normal", boss = true, raid = true,
	hp = 44800, atk = 900, def = 52, speed = 15, knockImmune = true, element = "fire", flame = 1.6,
	scale = 3.0, radius = 4.4, color = Color3.fromRGB(230, 90, 40),
	aggro = 70, leash = 160, homeLeash = true, attackRange = 14, windup = 0.7, cooldown = 1.8,
	pillars = { cd = 10, windup = 1.2, range = 70, extra = 5, radius = 8, mult = 1.1, color = Color3.fromRGB(255, 110, 40), element = "fire" },
	aura = { radius = 6, mult = 0.1, element = "fire" },
	essenceDrop = 0.2,
	exp = 56000,
}
Monsters.list.PrimalWind = { -- 원작: 1등급 원시 정령 → 바람 타입(설계)
	name = "바람의 원시 정령", kind = "werewolf", look = "shade", grade = 1, rank = "normal", boss = true, raid = true,
	hp = 44800, atk = 820, def = 50, speed = 20, knockImmune = true, element = "wind", physRes = 0.2,
	scale = 3.0, radius = 4.0, color = Color3.fromRGB(170, 230, 200),
	aggro = 70, leash = 160, homeLeash = true, attackRange = 12, windup = 0.5, cooldown = 1.5,
	lungeRange = 40, lungeCd = 7, lungeSpeed = 90, lungeTime = 0.35,
	stormEye = { cd = 18, radius = 26, dur = 4, pull = 5, mult = 0.25 }, -- 회오리(설계)
	essenceDrop = 0.2,
	exp = 56000,
}
Monsters.list.EarthSpirit = { -- 설계 3등급: 대지의 정령(이터널 홀 대지 지대·원시 정령의 땅)
	name = "대지의 정령", kind = "melee", look = "golem", grade = 3, rank = "normal",
	hp = 7600, atk = 205, def = 42, speed = 13, element = "earth", physRes = 0.2,
	scale = 1.5, radius = 2.2, color = Color3.fromRGB(150, 120, 80),
	aggro = 40, leash = 130, attackRange = 9, windup = 0.6, cooldown = 1.8,
	essenceDrop = 0.05,
	exp = 2800,
}
Monsters.list.WaterSpirit = { -- 설계 3등급: 물의 정령
	name = "물의 정령", kind = "archer", look = "shade", grade = 3, rank = "normal",
	hp = 6800, atk = 210, def = 34, speed = 16, element = "water",
	scale = 1.4, radius = 1.8, color = Color3.fromRGB(80, 140, 220),
	aggro = 44, leash = 140, attackRange = 6, windup = 0.5, cooldown = 1.6,
	keepAway = 16, shootRange = 38, shootCd = 2.0, projSpeed = 80, bolt = Color3.fromRGB(120, 170, 255),
	hitStatus = { slow = { mult = 0.7, dur = 1.5 } }, hitNote = "물살",
	essenceDrop = 0.05,
	exp = 2800,
}
Monsters.list.FireSpirit = { -- 설계 3등급: 화염의 정령
	name = "화염의 정령", kind = "archer", look = "ifrit", grade = 3, rank = "normal",
	hp = 6800, atk = 220, def = 34, speed = 16, element = "fire", flame = 1.0,
	scale = 1.3, radius = 1.8, color = Color3.fromRGB(230, 90, 40),
	aggro = 44, leash = 140, attackRange = 6, windup = 0.5, cooldown = 1.6,
	keepAway = 14, shootRange = 36, shootCd = 1.8, projSpeed = 85, bolt = Color3.fromRGB(255, 120, 50),
	essenceDrop = 0.05,
	exp = 2800,
}
Monsters.list.WindSpirit = { -- 설계 3등급: 바람의 정령
	name = "바람의 정령", kind = "werewolf", look = "shade", grade = 3, rank = "normal",
	hp = 6600, atk = 200, def = 32, speed = 21, element = "wind",
	scale = 1.3, radius = 1.8, color = Color3.fromRGB(170, 230, 200),
	aggro = 46, leash = 140, attackRange = 8, windup = 0.4, cooldown = 1.3,
	lungeRange = 26, lungeCd = 6, lungeSpeed = 80, lungeTime = 0.3,
	essenceDrop = 0.05,
	exp = 2800,
}
Monsters.list.ShardSoil = { -- 원작: 원시 정령의 땅 곳곳의 세 가지 파편(합쳐 10개) → 흙 파편(설계)
	name = "흙 파편", kind = "melee", look = "shard", grade = 9, rank = "device", static = true, noLoot = true,
	hp = 2500, atk = 0, def = 20, speed = 0, knockImmune = true,
	scale = 0.7, radius = 2, color = Color3.fromRGB(120, 90, 60),
	aggro = 0, leash = 0, attackRange = 0, windup = 1, cooldown = 1,
	exp = 0,
}
Monsters.list.ShardStone = { -- 원작 파편 → 바위 파편(설계)
	name = "바위 파편", kind = "melee", look = "shard", grade = 9, rank = "device", static = true, noLoot = true,
	hp = 3500, atk = 0, def = 30, speed = 0, knockImmune = true,
	scale = 0.8, radius = 2, color = Color3.fromRGB(110, 110, 116),
	aggro = 0, leash = 0, attackRange = 0, windup = 1, cooldown = 1,
	exp = 0,
}
Monsters.list.ShardCrystal = { -- 원작 파편 → 수정 파편(설계)
	name = "수정 파편", kind = "melee", look = "shard", grade = 9, rank = "device", static = true, noLoot = true,
	hp = 3000, atk = 0, def = 25, speed = 0, knockImmune = true,
	scale = 0.7, radius = 2, color = Color3.fromRGB(150, 220, 230),
	aggro = 0, leash = 0, attackRange = 0, windup = 1, cooldown = 1,
	exp = 0,
}
---------------------------------------------------------------- 9층 균열 지옥성 (Config/Rifts.luau 머리말)
Monsters.list.HellHound = { -- 원작: 6등급 헬 하운드(호랑이만 한 눈 넷 달린 들개, 온몸이 검은 불꽃) → 지옥성에(설계 배치)
	name = "헬 하운드", kind = "wolf", look = "hound", grade = 6, rank = "normal",
	hp = 1500, atk = 40, def = 20, speed = 20, element = "fire", flame = 1.2,
	scale = 1.4, radius = 1.8, color = Color3.fromRGB(30, 22, 22),
	aggro = 40, smell = 24, leash = 130, attackRange = 8, windup = 0.35, cooldown = 1.2,
	lungeSpeed = 60, lungeTime = 0.25,
	essenceDrop = 0.06,
	exp = 160,
}
Monsters.list.HellGuard = { -- 원작 이름: 6등급 지옥 수호병 → 지옥성 성문 경비(모습·패턴 설계)
	name = "지옥 수호병", kind = "melee", look = "steelguard", grade = 6, rank = "normal",
	hp = 1500, atk = 37, def = 26, speed = 14, element = "fire",
	scale = 1.3, radius = 1.8, color = Color3.fromRGB(80, 30, 26),
	aggro = 34, leash = 120, attackRange = 8, windup = 0.5, cooldown = 1.5,
	essenceDrop = 0.06,
	exp = 160,
}
Monsters.list.HellKnight = { -- 설계 2등급: 지옥 기사(지옥성의 기사단)
	name = "지옥 기사", kind = "melee", look = "dullahan", grade = 2, rank = "normal",
	hp = 10100, atk = 350, def = 47, speed = 17, element = "fire", flame = 1.3,
	scale = 1.7, radius = 2.2, color = Color3.fromRGB(110, 30, 24),
	aggro = 46, leash = 140, attackRange = 10, windup = 0.55, cooldown = 1.6,
	slam = { cd = 10, windup = 0.9, reach = 6, radius = 9, mult = 1.0, knock = 10, stagger = 0.4 }, -- 지옥검 내려찍기(설계)
	essenceDrop = 0.05,
	exp = 7000,
}
Monsters.list.Abyssfish = { -- 원작: 9등급 심연어(9층 균열에서 처음 발견) → 검은 해자에(설계 배치), 모습 설계
	name = "심연어", kind = "wolf", look = "imugi", grade = 9, rank = "normal",
	hp = 110, atk = 11, def = 3, speed = 16, element = "dark",
	scale = 0.5, radius = 1.0, color = Color3.fromRGB(30, 34, 60),
	aggro = 26, smell = 12, leash = 80, attackRange = 5, windup = 0.4, cooldown = 1.4,
	lungeSpeed = 50, lungeTime = 0.2,
	essenceDrop = 0.1,
	exp = 30,
}
Monsters.list.Ramansis = { -- 원작: 라망시스(9층 균열 히든 피스로만 마주친다) → 등급(3, 「정수 목록」 탭)·모습·패턴 설계
	name = "라망시스", kind = "werewolf", look = "chimera", grade = 3, rank = "normal", boss = true,
	hp = 22700, atk = 284, def = 37, speed = 19, element = "dark",
	scale = 2.2, radius = 3.0, color = Color3.fromRGB(90, 40, 110),
	aggro = 60, leash = 160, attackRange = 10, windup = 0.45, cooldown = 1.4,
	lungeRange = 34, lungeCd = 7, lungeSpeed = 80, lungeTime = 0.35,
	pillars = { cd = 11, windup = 1.2, range = 50, extra = 3, radius = 7, mult = 1.1, color = Color3.fromRGB(170, 90, 230), element = "dark" },
	essenceDrop = 0.5,
	exp = 9000,
}
Monsters.list.Nibarok = { -- 「정수 목록」 탭: 균열 희귀 3등급(원작: 2등급급으로 귀한 정수) → 지옥성 검은 해자에 가끔(설계), 모습·패턴 설계
	name = "니바로크", kind = "werewolf", look = "tiger", grade = 3, rank = "normal",
	hp = 7100, atk = 215, def = 36, speed = 22, element = "dark",
	scale = 1.6, radius = 2.2, color = Color3.fromRGB(50, 44, 66),
	aggro = 50, leash = 150, attackRange = 8, windup = 0.4, cooldown = 1.3,
	lungeRange = 30, lungeCd = 6, lungeSpeed = 85, lungeTime = 0.3,
	essenceDrop = 0.3,
	exp = 4000,
}
Monsters.list.Taurburd = { -- 원작: 1등급 타우르부르드(9층 균열 지옥성 안에서만 나오는 수호자) → 지옥의 황소(모습·패턴 설계)
	name = "타우르부르드", kind = "melee", look = "minotaur", grade = 1, rank = "guardian", boss = true, raid = true,
	hp = 44800, atk = 850, def = 54, speed = 15, knockImmune = true, element = "fire", flame = 1.5,
	scale = 3.0, radius = 4.6, color = Color3.fromRGB(70, 24, 20),
	aggro = 80, leash = 220, homeLeash = true, attackRange = 14, windup = 0.75, cooldown = 1.8,
	slam = { cd = 8, windup = 1.0, reach = 5, radius = 14, mult = 1.1, knock = 16, stagger = 0.6 }, -- [지옥불 내려찍기](설계)
	pillars = { cd = 12, windup = 1.3, range = 70, extra = 4, radius = 8, mult = 1.0, color = Color3.fromRGB(255, 80, 40), element = "fire" }, -- [화염 기둥](설계)
	aura = { radius = 4, mult = 0.08, element = "fire" },
	exp = 56000,
}
---------------------------------------------------------------- 9층 별무덤 (3등급이 보통 몬스터, 2등급 기가제르오스는 운석에서, 1등급 특수 보스 — Config/Floor9.luau)
Monsters.list.Bayon = { -- 원작: 3등급 바이욘(옛바위 초원). 3등급 중 유일한 소형, 인간형 불사종, 되살아난 고대 영웅 — 정수를 써서 싸운다 → 패턴 설계
	name = "바이욘", kind = "werewolf", look = "skeleton", grade = 3, rank = "normal",
	hp = 6800, atk = 215, def = 38, speed = 19, element = "dark",
	scale = 1.25, radius = 1.6, color = Color3.fromRGB(190, 176, 140),
	aggro = 46, leash = 150, attackRange = 8, windup = 0.45, cooldown = 1.4,
	lungeRange = 22, lungeCd = 8, lungeSpeed = 64, lungeTime = 0.3,
	pillars = { cd = 14, windup = 1.3, range = 40, extra = 1, radius = 6, mult = 1.0, color = Color3.fromRGB(150, 120, 220), element = "dark" }, -- 정수 이능(설계)
	essenceDrop = 0.05,
	exp = 2800,
}
Monsters.list.Ogre = { -- 원작: 3등급 오우거(단독으로 다니는 보스급, 「숲의 폭군」, 육탄 능력은 지상 최고) → 옛바위 초원에 혼자(설계 배치)
	name = "오우거", kind = "melee", look = "troll", grade = 3, rank = "normal",
	hp = 8200, atk = 240, def = 40, speed = 16, physRes = 0.35, knockImmune = true,
	scale = 2.3, radius = 3.0, color = Color3.fromRGB(150, 110, 80),
	aggro = 44, leash = 150, attackRange = 11, windup = 0.65, cooldown = 1.7,
	slam = { cd = 9, windup = 1.0, reach = 5, radius = 11, mult = 1.1, knock = 14, stagger = 0.6 }, -- 휘두르기(설계 패턴)
	essenceDrop = 0.05,
	exp = 3000,
}
Monsters.list.VolHerchan = { -- 원작: 3등급 볼-헤르찬(군집 개체, 온몸이 껍질로 덮인 초대형, 최상위 방어력) → 맹독 용암지 무리(설계 배치)
	name = "볼-헤르찬", kind = "melee", look = "turtle", grade = 3, rank = "normal",
	hp = 7600, atk = 200, def = 50, speed = 11, physRes = 0.5, knockImmune = true, element = "poison",
	scale = 2.2, radius = 3.2, color = Color3.fromRGB(110, 140, 90),
	aggro = 36, leash = 120, attackRange = 10, windup = 0.7, cooldown = 1.9,
	essenceDrop = 0.05,
	exp = 2800,
}
Monsters.list.Popensis = { -- 원작 이름: 포펜시스(맹독 용암지, 평타로도 잡는 하위 잡몹, 3등급 미만) → 4등급·모습 설계
	name = "포펜시스", kind = "melee", look = "frog", grade = 4, rank = "normal",
	hp = 3400, atk = 108, def = 24, speed = 15, element = "poison",
	scale = 1.3, radius = 1.8, color = Color3.fromRGB(150, 180, 60),
	aggro = 36, leash = 120, attackRange = 7, windup = 0.45, cooldown = 1.5,
	hitStatus = { poison = { dps = 18, dur = 4 } }, hitNote = "맹독",
	essenceDrop = 0.06,
	exp = 1200,
}
Monsters.list.Hopfish = { -- 원작: 5등급 홉피시(어류종, 망둥어처럼 생김, 6층 대해 혹은 9층 꿈결 폭포에만) → 패턴 설계
	name = "홉피시", kind = "wolf", look = "frog", grade = 5, rank = "normal",
	hp = 2700, atk = 74, def = 22, speed = 17, element = "water",
	scale = 1.2, radius = 1.6, color = Color3.fromRGB(110, 140, 150),
	aggro = 36, smell = 16, leash = 120, attackRange = 9, windup = 0.4, cooldown = 1.6,
	lungeSpeed = 55, lungeTime = 0.25,
	essenceDrop = 0.06,
	exp = 700,
}
Monsters.list.Nightmare = { -- 원작 이름: 4등급 나이트메어 → 꿈결 폭포에(설계 배치), 악몽의 말(모습·패턴 설계)
	name = "나이트메어", kind = "werewolf", look = "hound", grade = 4, rank = "normal",
	hp = 4600, atk = 124, def = 28, speed = 21, element = "dark",
	scale = 1.6, radius = 2.2, color = Color3.fromRGB(60, 40, 90),
	aggro = 44, leash = 140, attackRange = 8, windup = 0.45, cooldown = 1.6,
	lungeRange = 26, lungeCd = 8, lungeSpeed = 66, lungeTime = 0.3,
	hitStatus = { slow = { mult = 0.6, dur = 2 } }, hitNote = "악몽",
	essenceDrop = 0.06,
	exp = 1400,
}
Monsters.list.ZombieLord = { -- 원작 이름: 좀비 로드(용골산, 고점은 낮으나 물량으로 미는 언데드 잡몹) → 4등급 설계
	name = "좀비 로드", kind = "ghoul", look = "ghoul", grade = 4, rank = "normal",
	hp = 4000, atk = 112, def = 26, speed = 13, element = "dark",
	scale = 1.5, radius = 2.0, color = Color3.fromRGB(90, 104, 80),
	aggro = 36, leash = 120, attackRange = 7, windup = 0.55, cooldown = 1.7,
	hitStatus = { slow = { mult = 0.75, dur = 1.5 } }, hitNote = "썩은 손",
	essenceDrop = 0.06,
	exp = 1200,
}
Monsters.list.GigaZeros = { -- 원작: 2등급 기가제르오스(9층에서만, 운석 크레이터에 벼락이 내리꽂히며 생겨난다). 빛으로 된 거대한 인간형, 강력한 전기 이능, 엄청 민첩
	name = "기가제르오스", kind = "werewolf", look = "thunder", grade = 2, rank = "normal", boss = true, raid = true,
	hp = 32300, atk = 470, def = 45, speed = 22, knockImmune = true, element = "lightning",
	scale = 2.8, radius = 3.2, color = Color3.fromRGB(150, 210, 255),
	aggro = 70, leash = 220, attackRange = 11, windup = 0.4, cooldown = 1.3,
	lungeRange = 40, lungeCd = 6, lungeSpeed = 90, lungeTime = 0.35,
	pillars = { cd = 9, windup = 1.1, range = 60, extra = 4, radius = 7, mult = 1.2, color = Color3.fromRGB(170, 220, 255), element = "lightning" }, -- 벼락 줄기(설계)
	essenceDrop = 0.05,
	exp = 14000,
}
Monsters.list.Drizen = { -- 원작: 1등급 드라이즌(환상종, 꿈결 폭포 특수 보스, 거대한 뱀). 오오라형 [꿈꾸는 연못]: 범위 안에서 모든 피해·해로운 효과 무효
	name = "드라이즌", kind = "melee", look = "imugi", grade = 1, rank = "normal", boss = true, raid = true,
	hp = 44800, atk = 850, def = 54, speed = 16, knockImmune = true, element = "water",
	scale = 3.0, radius = 4.6, color = Color3.fromRGB(120, 100, 180),
	aggro = 70, leash = 160, homeLeash = true, attackRange = 15, windup = 0.7, cooldown = 1.9,
	slam = { cd = 9, windup = 1.0, reach = 5, radius = 15, mult = 1.1, knock = 14, stagger = 0.6 }, -- 꼬리 휩쓸기(설계)
	pillars = { cd = 12, windup = 1.4, range = 70, extra = 3, radius = 8, mult = 1.0, color = Color3.fromRGB(140, 180, 255), element = "water" }, -- 물기둥(설계)
	essenceDrop = 0.2,
	exp = 56000,
}
Monsters.list.BonePart = { -- 원작: 본 드래곤 부위 파괴 시 생명력 10% 감소 → 설계: 드러난 뼈 부위(따라다니는 표적)
	name = "용골 부위", kind = "melee", look = "circle", grade = 9, rank = "device", static = true, noLoot = true,
	hp = 7000, atk = 0, def = 54, speed = 0, knockImmune = true,
	scale = 0.8, radius = 2.4, color = Color3.fromRGB(230, 220, 196),
	aggro = 0, leash = 0, attackRange = 0, windup = 1, cooldown = 1,
	exp = 0,
}
Monsters.list.BoneDragon = { -- 원작: 1등급 본 드래곤(용골산 특수 보스, 불사종 용족). [본 브레스], 3페이즈 전까지 마법 100% 면역, 부위 파괴 시 생명력 10% 감소
	name = "본 드래곤", kind = "melee", look = "dragon", grade = 1, rank = "normal", boss = true, raid = true,
	hp = 44800, atk = 850, def = 54, speed = 13, knockImmune = true, element = "dark", physRes = 0.2,
	scale = 3.0, radius = 5.0, color = Color3.fromRGB(214, 206, 186),
	aggro = 80, leash = 200, homeLeash = true, attackRange = 15, windup = 0.8, cooldown = 2.0,
	slam = { cd = 9, windup = 1.1, reach = 4, radius = 15, mult = 1.1, knock = 16, stagger = 0.7 },
	essenceDrop = 0.2,
	exp = 56000,
}
Monsters.list.PrimordialDragon = { -- 원작: 태고룡(태고의 땅에서 특수 조건으로 부른다, 주인공이 수백 번 트라이 끝에 잡은 존재) → 등급(1)·패턴·조건 설계
	name = "태고룡", kind = "melee", look = "dragon", grade = 1, rank = "normal", boss = true, raid = true,
	hp = 67200, atk = 950, def = 60, speed = 15, knockImmune = true, element = "earth",
	scale = 3.6, radius = 6.0, color = Color3.fromRGB(176, 140, 70),
	aggro = 90, leash = 240, homeLeash = true, attackRange = 17, windup = 0.8, cooldown = 1.9,
	slam = { cd = 8, windup = 1.1, reach = 5, radius = 17, mult = 1.2, knock = 18, stagger = 0.7 },
	pillars = { cd = 11, windup = 1.3, range = 80, extra = 5, radius = 9, mult = 1.2, color = Color3.fromRGB(200, 160, 90), element = "earth" }, -- 대지 붕괴(설계)
	stormEye = { cd = 22, radius = 28, dur = 4, pull = 5, mult = 0.25 }, -- 태고의 회오리(설계)
	essenceDrop = 0.25,
	exp = 90000,
}

-- 훈련장 허수아비(광장): 죽지 않고, 보상 없음. 치면 훈련 횟수가 쌓인다(TrainingService)
Monsters.list.Dummy = {
	name = "허수아비", kind = "dummy", grade = 9, rank = "dummy", dummy = true,
	hp = 1000, atk = 0, def = 0, speed = 0,
	scale = 1, radius = 1.4, color = Color3.fromRGB(176, 140, 88),
	leash = 0, attackRange = 0, windup = 1, cooldown = 1,
	exp = 0,
}

-- 등급 기준표(12-03 밸런스 재조정, 설계). 원작처럼 등급 = 절대 강함: 같은 등급이면 어느 층에 나와도 같은 급.
--   일반 몬스터 "중간값"이다. 몬스터마다 성격(탱커·원거리·떼거리)에 따라 이 값의 약 0.4~2배 안에서 정한다.
--   기준: 그 등급을 주로 사냥하는 플레이어(한 등급 아래 정수를 칸 수만큼 — 9:없음 / 8:9 / 7:8·8 / 6:7·7 / 5:6·6·6 / 4:5·5·5 …)가
--     기본 공격 약 15~28타에 잡고(깊을수록 조금씩 질겨짐), 약 10대(깊을수록 7~8대) 맞으면 쓰러지는 선.
--     9~6등급은 이미 만든 1~5층 수치가 기준점, 5등급부터 공격력이 플레이어 성장(실질 체력 ×1.6~1.8/등급)을 따라감
--   보스(필드 보스·웨이브 보스) = 기준 × BOSS. 정예 = 일반 × ELITE. 장비가 들어오면 다시 맞춘다
--   3등급 이상이 7층처럼 「층 기준보다 높게」 나오면 인원수에 비례해 체력이 느는 레이드 보스로(7층 만들 때)
Monsters.GRADE = {
	[9] = { hp = 110, atk = 11, def = 3 },
	[8] = { hp = 440, atk = 22, def = 8 },
	[7] = { hp = 840, atk = 30, def = 12 },
	[6] = { hp = 1500, atk = 37, def = 20 },
	[5] = { hp = 2800, atk = 74, def = 24 },
	[4] = { hp = 4700, atk = 120, def = 30 },
	[3] = { hp = 7100, atk = 210, def = 37 },
	[2] = { hp = 10100, atk = 350, def = 45 },
	[1] = { hp = 14000, atk = 630, def = 54 },
}
Monsters.BOSS = { hp = 3.2, atk = 1.35 }

-- 정예: 일반 몬스터의 강화판(이름 앞 ◆, 금빛 윤곽). 무리마다 groupChance 확률로 하나가 정예로 나온다(설계)
-- 정수 드롭률·경험치는 rank = "elite" 기준(Essences.DROP·exp 배수)
Monsters.ELITE = { groupChance = 0.3, hp = 3.5, atk = 1.5, def = 1.5, scale = 1.25, speed = 1.05, exp = 3, reach = 1.1 } -- 12-10: 무리 수가 1/3로 줄어 groupChance 0.2 → 0.3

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

---------------------------------------------------------------- 1~7층 균열 몬스터 (12-03 밤, 형태만)
-- 원작 근거·설계 구분은 Config/Rifts.luau 머리말. 이름·등급은 원작(나무위키 설정/몬스터·설정/미궁), 모습·수치·패턴은 설계.
-- 수치는 위 등급 기준표에서 배수로: mob(일반·중간 보스) · guard(균열 수호자 = 보스 배수, 근처 인원수만큼 체력 = 레이드)
-- 원작 「무등급」 데드맨 무리는 9등급 수치 + 마석 없음
local RIFT_EXP = { [9] = 12, [8] = 60, [7] = 120, [6] = 300, [5] = 750, [4] = 1400, [3] = 5000, [2] = 14000, [1] = 30000 }
local function fillRift(t, grade: number, hm: number, am: number)
	local g = Monsters.GRADE[grade]
	t.grade = grade
	t.hp = math.floor(g.hp * hm)
	t.atk = math.floor(g.atk * am * 10 + 0.5) / 10
	t.def = math.floor(g.def * (t.defM or 1) + 0.5)
	t.defM = nil
	t.rank = t.rank or "normal"
	t.exp = t.exp or math.floor(RIFT_EXP[grade] * math.max(1, hm * 0.8))
	t.aggro = t.aggro or 30
	t.leash = t.leash or 100
	t.windup = t.windup or 0.5
	t.cooldown = t.cooldown or 1.6
	t.speed = t.speed or 14
	return t
end
local function rmob(id: string, grade: number, hm: number, am: number, t)
	Monsters.list[id] = fillRift(t, grade, hm, am)
end
local function rguard(id: string, grade: number, hm: number, am: number, t)
	t.rank, t.boss, t.raid, t.knockImmune, t.homeLeash = "guardian", true, true, true, true
	t.leash = t.leash or 200
	t.aggro = t.aggro or 70
	t.exp = RIFT_EXP[grade] * 2
	Monsters.list[id] = fillRift(t, grade, Monsters.BOSS.hp * hm, Monsters.BOSS.atk * am)
end
local function rdevice(id: string, name: string, look: string, hp: number, color: Color3, scale: number)
	Monsters.list[id] = {
		name = name, kind = "melee", look = look, grade = 9, rank = "device", static = true, noLoot = true,
		hp = hp, atk = 0, def = 30, speed = 0, knockImmune = true,
		scale = scale, radius = 2.4 * scale, color = color,
		aggro = 0, leash = 0, attackRange = 0, windup = 1, cooldown = 1, exp = 0,
	}
end
local function RGB(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local SLAM = function(radius: number, mult: number, cd: number?)
	return { cd = cd or 9, windup = 1.0, reach = 3, radius = radius, mult = mult, knock = 8, stagger = 0.4 }
end

-- 1층 핏빛성채
rmob("Deadman", 9, 0.7, 0.8, { name = "데드맨", kind = "skeleton", look = "ghoul", scale = 1.0, radius = 1.5, color = RGB(110, 120, 96), speed = 13, attackRange = 5.5, noManastone = true, exp = 6 })
rmob("SoldierDeadman", 9, 1.1, 1.0, { name = "병사 데드맨", kind = "skeleton", look = "skeleton", gear = "sword", scale = 1.05, radius = 1.5, color = RGB(124, 112, 92), attackRange = 6, noManastone = true, exp = 8 })
rmob("CommanderDeadman", 9, 2.6, 1.3, { name = "지휘관 데드맨", kind = "skeleton", look = "skeleton", gear = "sword", scale = 1.35, radius = 1.9, color = RGB(100, 92, 80), attackRange = 6.5, slam = SLAM(6, 1.4), noManastone = true, exp = 20 })
rmob("CorpseGolem", 7, 4.0, 1.2, { name = "시체골렘", kind = "golem", look = "golem", scale = 2.4, radius = 3, color = RGB(150, 110, 100), speed = 10, attackRange = 8, knockImmune = true, slam = SLAM(9, 1.5, 8), hitStatus = { poison = { dps = 8, dur = 4 } }, hitNote = "살점폭발 · 산성독", elemMult = { fire = 1.5 } }) -- 원작: 불이 약점
rmob("GargoyleStatue", 8, 1.2, 1.0, { name = "가고일 석상", kind = "golem", look = "golem", scale = 1.5, radius = 2.2, color = RGB(112, 112, 118), speed = 12, aggro = 22, attackRange = 6.5, suppress = { cd = 14, windup = 0.8, range = 16, dur = 3 } }) -- [석화](원작) → 진압 틀로
rmob("BoneKnight", 7, 1.2, 1.1, { name = "본 나이트", kind = "skeleton", look = "skeleton", gear = "sword", scale = 1.3, radius = 1.8, color = RGB(232, 228, 212), speed = 15, attackRange = 6.5, slam = SLAM(6, 1.3) })
rguard("Blatter", 6, 1, 1, { name = "저주받은 기사 블라터", kind = "melee", look = "dullahan", scale = 2.2, radius = 2.8, color = RGB(40, 34, 44), speed = 15, attackRange = 9, physRes = 0.3, element = "dark", slam = SLAM(10, 1.3) })
rguard("Camborimer", 5, 1.3, 1.2, { name = "뱀파이어 공작 캠보르미어", kind = "melee", look = "cultist", scale = 1.7, radius = 2.1, color = RGB(120, 20, 30), speed = 18, attackRange = 7, element = "dark", magicRes = 0.2, regen = 0.006, regenDelay = 3 })
-- 1층 빙하굴
rmob("FrostWolf", 9, 0.9, 0.9, { name = "서리 늑대", kind = "wolf", scale = 1.0, radius = 1.7, color = RGB(214, 226, 236), speed = 22, aggro = 34, smell = 18, attackRange = 9, windup = 0.35, lungeSpeed = 50, lungeTime = 0.22, element = "frost" })
rmob("Yeti", 7, 1.6, 1.0, { name = "예티", kind = "melee", look = "bear", scale = 1.9, radius = 2.6, color = RGB(236, 240, 244), attackRange = 7.5, element = "frost", slam = SLAM(7, 1.4), hitStatus = { slow = { mult = 0.7, dur = 2 } }, hitNote = "오한" })
rmob("Katumba", 7, 5.0, 1.4, { name = "설원의 군주 카툼바", kind = "golem", look = "bear", scale = 2.6, radius = 3.2, color = RGB(250, 252, 255), speed = 13, attackRange = 8.5, knockImmune = true, element = "frost", suppress = { cd = 12, windup = 0.8, range = 18, dur = 4 }, slam = SLAM(9, 1.5) }) -- 상위 변이종 예티 [진압](원작)
rmob("IceGolem", 8, 1.4, 0.9, { name = "아이스 골렘", kind = "golem", look = "golem", scale = 1.8, radius = 2.6, color = RGB(170, 210, 236), speed = 9, attackRange = 7, element = "frost", aura = { radius = 6, mult = 0.06, element = "frost" } }) -- 둔화 오러(원작) → 냉기 오러
rmob("Owlbear", 8, 1.3, 1.1, { name = "아울베어", kind = "melee", look = "bear", scale = 1.6, radius = 2.4, color = RGB(130, 112, 92), speed = 15, attackRange = 7, slam = SLAM(6, 1.3) })
rmob("IceOrc", 7, 1.0, 1.0, { name = "아이스 오크 전사", kind = "melee", look = "orc", gear = "greataxe", scale = 1.5, radius = 2.2, color = RGB(130, 170, 200), attackRange = 7 })
rmob("IceOrcShaman", 7, 0.8, 1.0, { name = "아이스 오크 주술사", kind = "archer", look = "orc", gear = "staff", scale = 1.4, radius = 2.0, color = RGB(150, 190, 220), speed = 12, attackRange = 5, keepAway = 16, shootRange = 30, shootCd = 2.8, projSpeed = 60, bolt = RGB(170, 230, 255), element = "frost" })
rguard("Tarunbas", 7, 1, 1, { name = "폭군 타룬바스", kind = "melee", look = "werewolf", scale = 2.6, radius = 3, color = RGB(222, 230, 238), speed = 18, attackRange = 9, element = "frost", elemMult = { lightning = 1.5 }, slam = SLAM(9, 1.3) }) -- 원작: 얼음 속성이라 전격에 약하다
rguard("Kirdui", 5, 1.2, 1.1, { name = "타락한 짐승 키르뒤", kind = "melee", look = "troll", scale = 3.4, radius = 3.8, color = RGB(40, 40, 44), speed = 16, attackRange = 11, regen = 0.012, regenDelay = 3 })
-- 1층 녹색 탄광
rmob("GoblinMiner", 8, 0.9, 1.0, { name = "고블린 광부", kind = "hobgoblin", scale = 1.0, radius = 1.6, color = RGB(96, 124, 62), speed = 15, attackRange = 6, slam = SLAM(5, 1.4, 10) })
rmob("MineralSlime", 8, 1.2, 0.8, { name = "광물 슬라임", kind = "melee", look = "slime", scale = 1.3, radius = 1.8, color = RGB(150, 150, 140), speed = 10, attackRange = 5, physRes = 0.3 })
rmob("Slime", 9, 0.8, 0.8, { name = "슬라임", kind = "melee", look = "slime", scale = 1.0, radius = 1.5, color = RGB(110, 220, 110), speed = 11, attackRange = 5 })
rmob("HobgoblinMiner", 7, 1.0, 1.0, { name = "홉고블린 광부", kind = "hobgoblin", scale = 1.5, radius = 2.2, color = RGB(80, 104, 56), attackRange = 7, slam = SLAM(7, 1.6, 8) })
rmob("CopperGolem", 7, 1.3, 0.9, { name = "코퍼 골렘", kind = "golem", look = "golem", scale = 1.8, radius = 2.6, color = RGB(184, 115, 51), speed = 9, attackRange = 7.5, knockImmune = true, slam = SLAM(8, 1.4) })
rmob("GoblinBomber", 6, 2.5, 1.0, { name = "고블린 폭탄병", kind = "goblin", scale = 1.3, radius = 1.8, color = RGB(120, 110, 60), speed = 13, attackRange = 5.5, keepAway = 14, throwRange = 26, throwCd = 2.2, projSpeed = 45, throwMult = 1.6 })
rguard("KingSlime", 6, 1, 1, { name = "킹 슬라임", kind = "melee", look = "slime", scale = 4.0, radius = 5, color = RGB(90, 210, 100), speed = 11, attackRange = 10, slam = SLAM(12, 1.3, 8) })
-- 1층 강철의 묘
rmob("Mummy", 9, 1.0, 1.0, { name = "머미", kind = "skeleton", look = "ghoul", scale = 1.05, radius = 1.5, color = RGB(200, 184, 150), speed = 12, attackRange = 5.5 })
rmob("Buriedan", 8, 1.0, 1.0, { name = "배리드언", kind = "skeleton", look = "skeleton", gear = "axe", scale = 1.3, radius = 1.8, color = RGB(90, 84, 76), attackRange = 6.5 })
rmob("GuardianEye", 8, 0.7, 1.0, { name = "수호자의 눈", kind = "archer", look = "eye", scale = 1.0, radius = 1.5, color = RGB(230, 200, 120), speed = 8, attackRange = 4, keepAway = 14, shootRange = 32, shootCd = 2.4, projSpeed = 80, bolt = RGB(255, 220, 120) })
rmob("IronCavalry", 7, 1.2, 1.1, { name = "철기병", kind = "werewolf", look = "steelguard", scale = 1.5, radius = 2.2, color = RGB(120, 124, 132), speed = 17, attackRange = 7, physRes = 0.25, lungeRange = 22, lungeCd = 7, lungeSpeed = 60, lungeTime = 0.3 })
rmob("IronLizardman", 7, 1.0, 1.0, { name = "아이언 리자드맨", kind = "melee", look = "lizard", scale = 1.3, radius = 1.8, color = RGB(110, 116, 124), speed = 16, attackRange = 6.5, physRes = 0.2 })
rguard("Ildium", 6, 1, 1, { name = "철인 일디움", kind = "melee", look = "steelguard", scale = 2.6, radius = 3.2, color = RGB(150, 154, 164), speed = 13, attackRange = 10, physRes = 0.35, slam = SLAM(10, 1.4) })
-- 2층 총포 사막
rmob("KoboldGunner", 8, 0.8, 1.2, { name = "코볼트 총잡이", kind = "archer", look = "kobold", scale = 1.0, radius = 1.5, color = RGB(150, 110, 80), speed = 15, attackRange = 4, keepAway = 18, shootRange = 40, shootCd = 1.8, projSpeed = 160, bolt = RGB(255, 230, 140) })
rmob("CannonGolem", 7, 1.4, 1.3, { name = "캐논 골렘", kind = "archer", look = "golem", scale = 2.0, radius = 2.8, color = RGB(90, 88, 84), speed = 7, attackRange = 6, keepAway = 20, shootRange = 46, shootCd = 4, projSpeed = 55, bolt = RGB(60, 56, 52), knockImmune = true })
rmob("WestSandman", 7, 1.0, 1.1, { name = "웨스트 샌드맨", kind = "archer", look = "sandman", scale = 1.4, radius = 2, color = RGB(200, 170, 120), speed = 13, attackRange = 5, keepAway = 18, shootRange = 38, shootCd = 2.2, projSpeed = 140, bolt = RGB(255, 230, 140) })
rguard("GunBoss", 6, 1, 1, { name = "총잡이 두목 코볼트", kind = "archer", look = "kobold", scale = 1.8, radius = 2.4, color = RGB(120, 80, 60), speed = 15, attackRange = 6, keepAway = 16, shootRange = 44, shootCd = 1.4, projSpeed = 170, bolt = RGB(255, 210, 100) })
-- 3층 백색신전
rmob("WhiteArmorGuard", 6, 1.2, 1.0, { name = "백갑 수호병", kind = "melee", look = "bluegiant", scale = 2.0, radius = 2.6, color = RGB(230, 230, 236), speed = 13, attackRange = 8, knockImmune = true, slam = SLAM(8, 1.4) })
rmob("GreenArmorScout", 6, 0.9, 1.1, { name = "녹갑 탐사병", kind = "werewolf", look = "bluegiant", scale = 1.7, radius = 2.2, color = RGB(110, 170, 110), speed = 18, attackRange = 7, lungeRange = 24, lungeCd = 6, lungeSpeed = 62, lungeTime = 0.3 })
rmob("SilverProphet", 6, 0.8, 1.1, { name = "은실의 예언병", kind = "archer", look = "cultist", scale = 1.5, radius = 2, color = RGB(200, 204, 214), speed = 12, attackRange = 5, keepAway = 18, shootRange = 32, shootCd = 2.6, projSpeed = 60, bolt = RGB(220, 224, 255), hitStatus = { fear = 0.6 }, hitNote = "예언" })
rmob("BlueWhiteJudge", 6, 0.9, 1.2, { name = "청백궁 심판자", kind = "archer", look = "bluegiant", gear = "bow", scale = 1.7, radius = 2.2, color = RGB(170, 200, 250), speed = 13, attackRange = 6, keepAway = 20, shootRange = 40, shootCd = 2.0, projSpeed = 120 })
rguard("DoomKnight", 5, 1, 1, { name = "종말의 기사", kind = "melee", look = "dullahan", scale = 1.8, radius = 2.2, color = RGB(60, 56, 70), speed = 17, attackRange = 8, slam = SLAM(9, 1.3) })
rmob("SpiritHorse", 7, 1.0, 1.0, { name = "혼령마", kind = "werewolf", look = "tiger", scale = 1.8, radius = 2.4, color = RGB(170, 190, 220), speed = 22, attackRange = 7, physRes = 0.3, lungeRange = 26, lungeCd = 6, lungeSpeed = 70, lungeTime = 0.3 })
-- 4층 황금 유적
rmob("GoldGolem", 5, 0.9, 0.9, { name = "황금 골렘", kind = "golem", look = "golem", scale = 1.9, radius = 2.6, color = RGB(230, 190, 70), speed = 9, attackRange = 7.5, knockImmune = true, slam = SLAM(8, 1.4) })
rmob("GoldScarab", 6, 0.7, 0.9, { name = "황금 풍뎅이", kind = "wolf", look = "crayfish", scale = 0.9, radius = 1.6, color = RGB(240, 200, 60), speed = 20, attackRange = 8, lungeSpeed = 50, lungeTime = 0.22 })
rguard("Kalpion", 4, 1, 1, { name = "황금독니 칼피온", kind = "werewolf", look = "imugi", scale = 2.0, radius = 3, color = RGB(230, 190, 70), speed = 17, attackRange = 10, element = "poison", lungeRange = 26, lungeCd = 8, lungeSpeed = 60, lungeTime = 0.35, hitStatus = { poison = { dps = 40, dur = 4 } }, hitNote = "황금 독니" })
-- 4층 도플갱어 숲
rmob("DoppelSpawn", 6, 0.7, 0.9, { name = "도플갱어 하위 개체", kind = "melee", look = "shade", scale = 1.0, radius = 1.5, color = RGB(60, 50, 80), speed = 16, attackRange = 6, noManastone = true }) -- 원작: 잡아도 마석을 뱉지 않는다
rmob("Manticore", 5, 1.6, 1.0, { name = "만티코어", kind = "werewolf", look = "chimera", scale = 2.0, radius = 2.8, color = RGB(190, 140, 80), speed = 18, attackRange = 9, knockImmune = true, lungeRange = 24, lungeCd = 7, lungeSpeed = 60, lungeTime = 0.3, slam = SLAM(8, 1.4) })
rmob("Bicorn", 5, 1.3, 1.0, { name = "이각수", kind = "werewolf", look = "goat", scale = 1.9, radius = 2.5, color = RGB(60, 56, 64), speed = 20, attackRange = 8, lungeRange = 24, lungeCd = 6, lungeSpeed = 64, lungeTime = 0.3 })
rmob("Kulbes", 5, 1.3, 1.0, { name = "큘베스", kind = "wolf", look = "hound", scale = 1.7, radius = 2.4, color = RGB(90, 60, 110), speed = 22, attackRange = 9, lungeSpeed = 56, lungeTime = 0.26, lungeStun = 0.8 })
rmob("DoppelSoldier", 5, 0.8, 1.0, { name = "도플갱어 분신", kind = "melee", look = "shade", gear = "sword", scale = 1.2, radius = 1.7, color = RGB(80, 70, 110), speed = 16, attackRange = 6.5, noManastone = true })
rmob("DoppelClone", 5, 0.35, 0.7, { name = "도플갱어 분신체", kind = "melee", look = "shade", scale = 1.0, radius = 1.5, color = RGB(30, 24, 40), speed = 17, attackRange = 6, noManastone = true, essenceDrop = 0, exp = 0 })
rguard("Doppelganger", 5, 1, 1, { name = "도플갱어", kind = "melee", look = "shade", scale = 1.0, radius = 1.6, color = RGB(20, 16, 26), speed = 18, attackRange = 7 }) -- 원작: 꼬마 모습 → 검은 점액질
-- 5층 불타는 숲 · 빛의 틈새 · 영혼의 요새 · 낙원의 섬
rguard("Pianil", 4, 1, 1, { name = "화주 피아닐", kind = "melee", look = "ifrit", scale = 2.0, radius = 2.6, color = RGB(255, 120, 40), speed = 14, attackRange = 9, element = "fire", flame = 1.2, aura = { radius = 5, mult = 0.1, element = "fire" }, slam = SLAM(9, 1.3) })
rmob("RiftLight", 5, 0.8, 1.0, { name = "틈새의 빛 정령", kind = "archer", look = "eye", scale = 1.2, radius = 1.7, color = RGB(236, 232, 255), speed = 12, attackRange = 4, keepAway = 16, shootRange = 30, shootCd = 2.4, projSpeed = 70, bolt = RGB(255, 250, 220), element = "holy" })
rguard("Herja", 4, 1, 1, { name = "지옥거인 헤르쟈", kind = "melee", look = "troll", scale = 3.4, radius = 3.8, color = RGB(120, 70, 90), speed = 14, attackRange = 12, slam = SLAM(12, 1.3) })
rdevice("SoulCore", "영혼의 마석", "eye", 6000, RGB(180, 140, 255), 1.6)
rguard("Hausiel", 4, 1, 1, { name = "영혼지기 하우시엘", kind = "archer", look = "eye", scale = 4.0, radius = 5, color = RGB(170, 120, 255), speed = 0, static = true, attackRange = 0, keepAway = 0, shootRange = 60, shootCd = 2.0, projSpeed = 60, bolt = RGB(200, 160, 255) })
rmob("Humerite", 5, 0.8, 0.9, { name = "휴머라이트", kind = "melee", look = "cultist", scale = 1.3, radius = 1.8, color = RGB(150, 130, 120), speed = 15, attackRange = 6.5 })
rmob("Illumanica", 4, 3.0, 1.2, { name = "일루마니카", kind = "melee", look = "dryad", scale = 2.4, radius = 3, color = RGB(140, 30, 50), attackRange = 9, knockImmune = true, slam = SLAM(9, 1.4) }) -- 원작: 4등급 상위 변이종(검붉은 샘)
rguard("Mortis", 3, 1, 1, { name = "몽상가 모르티스", kind = "archer", look = "angel", scale = 2.2, radius = 2.8, color = RGB(90, 80, 110), speed = 10, attackRange = 8, keepAway = 14, shootRange = 40, shootCd = 2.4, projSpeed = 60, bolt = RGB(200, 160, 255), element = "dark" })
-- 7층 발란티스의 묘궁
rmob("BalantisFixer", 7, 0.9, 1.1, { name = "발란티스 해결사", kind = "werewolf", look = "skeleton", gear = "sword", scale = 1.2, radius = 1.7, color = RGB(70, 80, 100), speed = 18, attackRange = 6.5, lungeRange = 20, lungeCd = 6, lungeSpeed = 60, lungeTime = 0.25 })
rmob("BalantisKnight", 6, 1.2, 1.0, { name = "발란티스 기사", kind = "melee", look = "dullahan", scale = 1.5, radius = 2.1, color = RGB(80, 96, 120), speed = 15, attackRange = 7.5, physRes = 0.2, slam = SLAM(7, 1.3) })
rmob("IceMass", 6, 1.5, 0.9, { name = "빙괴", kind = "golem", look = "golem", scale = 2.0, radius = 2.8, color = RGB(180, 220, 250), speed = 8, attackRange = 8, element = "frost", knockImmune = true, slam = SLAM(8, 1.3) })
rmob("FrozenMimic", 6, 1.2, 1.2, { name = "프로즌 미믹", kind = "melee", look = "crayfish", scale = 1.4, radius = 2, color = RGB(150, 190, 220), attackRange = 6.5, aggro = 10 }) -- 미믹: 가까이 가기 전엔 가만히(설계)
rmob("BalantisMage", 5, 0.8, 1.1, { name = "발란티스 마법사", kind = "archer", look = "cultist", scale = 1.4, radius = 1.9, color = RGB(60, 70, 110), speed = 12, attackRange = 5, keepAway = 18, shootRange = 34, shootCd = 2.6, projSpeed = 60, bolt = RGB(140, 200, 255), element = "frost" })
rmob("BalantisCourtKnight", 4, 1.2, 1.0, { name = "발란티스 궁정 기사", kind = "melee", look = "dullahan", scale = 1.8, radius = 2.4, color = RGB(110, 130, 170), speed = 15, attackRange = 8.5, physRes = 0.2, knockImmune = true, slam = SLAM(8, 1.4) })
rmob("BalantisSoldier", 6, 0.6, 0.8, { name = "발란티스 병사", kind = "melee", look = "skeleton", gear = "sword", scale = 1.2, radius = 1.6, color = RGB(40, 44, 60), speed = 16, attackRange = 6, noManastone = true, essenceDrop = 0, exp = 0 })
rguard("Balantis", 2, 1, 1, { name = "몰락의 별 발란티스", kind = "melee", look = "ghoul", scale = 3.4, radius = 3.6, color = RGB(30, 30, 36), speed = 14, attackRange = 12, onlyElement = "fire", magicRes = 0.2, slam = SLAM(12, 1.3) }) -- 원작: 불 속성 이외에는 공격이 통하지 않는다
rdevice("BalantisStar", "별", "eye", 9000, RGB(20, 20, 26), 2.4)
rguard("Gachabon", 2, 1, 1, { name = "가챠본", kind = "melee", look = "skeleton", scale = 3.2, radius = 3.4, color = RGB(200, 190, 170), speed = 15, attackRange = 11, element = "dark", slam = SLAM(12, 1.4) }) -- 원작 6등급 언데드 → 변종 수호자(상위 변이종) 2등급 수치(설계)
-- 희귀 보물 자리 · 균열 공용(12-04, 형태만)
-- 미믹(원작: 희귀종, 비선공 · 뒹굴거리는 상자 형태, [보물창고]) — 필드 보물 자리에 상자로 위장, 열면 깨어난다(설계). 잡으면 그 자리 보물을 떨군다
rmob("Mimic", 7, 2.2, 1.2, { name = "미믹", kind = "melee", look = "chest", scale = 1.3, radius = 1.9, color = RGB(120, 84, 50), speed = 16, aggro = 40, attackRange = 6, windup = 0.4, lungeRange = 16, lungeCd = 6, lungeSpeed = 55, lungeTime = 0.25 })
-- 임프(원작 7등급 「골밀도를 올려주는 정수, 적지만 항마력」 · 기획서 「균열 공용」) — 1~7층 균열 방에 가끔 한 마리(설계)
rmob("Imp", 7, 0.7, 1.0, { name = "임프", kind = "archer", look = "ifrit", scale = 0.8, radius = 1.3, color = RGB(190, 60, 50), speed = 17, attackRange = 4, keepAway = 14, shootRange = 30, shootCd = 2.2, projSpeed = 70, bolt = RGB(255, 140, 60), element = "fire" })

-- 몬스터는 돈을 떨구지 않는다 — 돈은 마석·전리품을 상점에 팔아서 번다. 마석 판매가·떨구는 개수는 Config/Manastones(12-05 등급별)

-- 마석 드롭(등급별 확률) — 설계. 마석 등급 = 몬스터 등급. 강화·제작·승계에 쓴다(amount는 옛 값, 지금은 안 씀). 노움 정수 패시브·드워프는 확률이 오른다
-- 12-23 사용자 「마석이 안 뜬다」: 9등급 8% → 15%(일반은 보상 ×2 라 실제 30%). 한 마리당 골드 가치는 그대로 두려고 판매가를 그만큼 내림(Manastones.PRICE)
--   마석은 이제 때린 사람 모두 각자 굴린다(예전엔 가장 많이 때린 한 명만)
Monsters.MANASTONE = {
	[9] = { chance = 0.15 }, [8] = { chance = 0.16 }, [7] = { chance = 0.17 },
	[6] = { chance = 0.18 }, [5] = { chance = 0.18 }, [4] = { chance = 0.19 },
	[3] = { chance = 0.20 }, [2] = { chance = 0.25 }, [1] = { chance = 0.30 },
}

-- 고블린 덫: 밟으면 피해 + 잠깐 묶임 + 중독
Monsters.TRAP = { damage = 10, root = 1.2, poison = { dps = 2, dur = 4 }, radius = 2.4 }

-- 12-10 사용자 결정: 몬스터 수를 1/3 수준으로 줄이고, 줄인 만큼 일반 몬스터를 더 강하게 + 보상 ×2
-- (판당 얻는 경험치·마석·정수·소재가 예전과 비슷하게). 정예·보스·레이드·수호자는 그대로.
-- loot = 정수·마석·소재·장비 드롭 확률에 곱한다(EssenceService·EquipmentService가 def.lootMult를 읽음)
Monsters.NORMAL_BUFF = { hp = 1.5, atk = 1.2, exp = 2, loot = 2 }

local buffCache = {}
function Monsters.buffed(id: string)
	local base = Monsters.list[id]
	if not base or base.rank ~= "normal" or base.boss or base.raid or base.dummy or base.noLoot then
		return base
	end
	local cached = buffCache[id]
	if cached then
		return cached
	end
	local B = Monsters.NORMAL_BUFF
	local e = table.clone(base)
	e.hp = math.floor(base.hp * B.hp)
	e.atk = if base.atk then base.atk * B.atk else nil
	e.exp = math.floor(Progression.monsterExp(base) * B.exp)
	e.lootMult = B.loot
	buffCache[id] = e
	return e
end

return Monsters
