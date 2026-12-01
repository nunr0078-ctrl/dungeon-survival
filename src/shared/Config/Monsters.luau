-- 몬스터 데이터 (원작 1층 수정동굴 네 종, 전부 9등급). 수치는 프로토타입 임시값.
-- kind: goblin(거리 두고 돌 던지기·독 단검·덫) / ghoul(앉아 있다가 가까이 오면 셋이 함께 돌진)
--       gnome(진흙 인형, 숨어 있다가 3m 안에서 드러남) / wolf(빠른 무리, 냄새로 추적, 돌진 물기)
local Monsters = {}

Monsters.list = {
	Goblin = {
		name = "고블린", kind = "goblin", grade = 9,
		hp = 70, atk = 7, def = 2, speed = 14,
		scale = 0.8, radius = 1.4, color = Color3.fromRGB(104, 140, 66),
		aggro = 26, leash = 60, attackRange = 5.5, windup = 0.35, cooldown = 1.3,
		keepAway = 9, throwRange = 24, throwCd = 2.4, projSpeed = 55, throwMult = 0.7,
		poison = { dps = 2, dur = 3 }, -- 독 묻은 단검
		exp = 12, gold = { 2, 5 },
	},
	Ghoul = {
		name = "구울", kind = "ghoul", grade = 9,
		hp = 150, atk = 11, def = 5, speed = 17,
		scale = 1, radius = 1.8, color = Color3.fromRGB(146, 150, 128),
		aggro = 11, leash = 55, attackRange = 5.5, windup = 0.4, cooldown = 1.4,
		exp = 25, gold = { 4, 9 },
	},
	Gnome = {
		name = "노움", kind = "gnome", grade = 9,
		hp = 80, atk = 13, def = 4, speed = 10,
		scale = 1, radius = 1.6, color = Color3.fromRGB(106, 84, 60),
		reveal = 9, -- 원작: 반경 3m 안에 들어와야 보인다 (1스터드 ≈ 0.35m)
		leash = 40, attackRange = 6, windup = 0.6, cooldown = 2.0,
		exp = 18, gold = { 3, 6 },
	},
	BladeWolf = {
		name = "칼날늑대", kind = "wolf", grade = 9,
		hp = 90, atk = 9, def = 3, speed = 22,
		scale = 1, radius = 1.7, color = Color3.fromRGB(86, 96, 116),
		aggro = 34, smell = 18, leash = 70, attackRange = 9, windup = 0.35, cooldown = 1.6,
		lungeSpeed = 50, lungeTime = 0.22,
		exp = 20, gold = { 3, 7 },
	},
}

-- 고블린 덫: 밟으면 피해 + 잠깐 묶임 + 중독
Monsters.TRAP = { damage = 10, root = 1.2, poison = { dps = 2, dur = 4 }, radius = 2.4 }

return Monsters
