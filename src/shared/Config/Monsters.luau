-- 몬스터 데이터. 1층 수정동굴: 방위별로 다른 몬스터 (고블린·구울·노움·칼날늑대), 중심부는 안전지대.
-- 수치는 프로토타입 임시값. kind: melee(근접), lunge(돌진 물기), ranged(원거리, 거리 유지)
local Monsters = {}

Monsters.list = {
	Goblin = {
		name = "고블린", kind = "melee",
		hp = 70, atk = 7, def = 2, speed = 13,
		scale = 0.9, radius = 1.5, color = Color3.fromRGB(100, 150, 70),
		aggro = 28, leash = 60, attackRange = 5, windup = 0.45, cooldown = 1.4,
		exp = 12, gold = { 2, 5 },
	},
	Ghoul = {
		name = "구울", kind = "melee",
		hp = 160, atk = 11, def = 6, speed = 9,
		scale = 1.15, radius = 1.9, color = Color3.fromRGB(150, 150, 140),
		aggro = 24, leash = 55, attackRange = 6, windup = 0.7, cooldown = 2.0,
		exp = 25, gold = { 4, 9 },
	},
	Gnome = {
		name = "노움", kind = "ranged",
		hp = 50, atk = 8, def = 1, speed = 12,
		scale = 0.7, radius = 1.2, color = Color3.fromRGB(150, 110, 70),
		aggro = 32, leash = 60, attackRange = 26, keepAway = 14, windup = 0.6, cooldown = 2.2,
		projSpeed = 45,
		exp = 15, gold = { 3, 6 },
	},
	BladeWolf = {
		name = "칼날늑대", kind = "lunge",
		hp = 90, atk = 9, def = 3, speed = 21,
		scale = 0.9, radius = 1.6, color = Color3.fromRGB(90, 100, 125),
		aggro = 34, leash = 70, attackRange = 9, windup = 0.35, cooldown = 1.6,
		lungeSpeed = 48, lungeTime = 0.22,
		exp = 20, gold = { 3, 7 },
	},
}

Monsters.RESPAWN_TIME = 15

return Monsters
