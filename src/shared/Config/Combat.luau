-- 전투 공통 수치 (프로토타입 임시값 — 플레이해 보며 조정)
local Workspace = game:GetService("Workspace")
local Races = require(script.Parent.Races)

local Combat = {}

-- 전투 자원 방식 (미정 → 프로토타입에서 비교)
--   soul         : 영혼력 단독. 스킬만 영혼력을 쓰고, 회피는 쿨타임만 있다.
--   soul_stamina : 영혼력 + 기력. 회피·기본 공격이 기력을 쓰고, 영혼력은 천천히 찬다.
-- 12-02 혼합 방식으로 확정. 실행 중에는 Workspace 속성 "ResourceMode"가 우선한다 (스튜디오 채팅 /mode 로 바꿈).
Combat.DEFAULT_MODE = "soul_stamina" -- 12-02 확정: 영혼력+기력 혼합
Combat.MODES = {
	soul = {
		label = "영혼력 단독",
		soulRegen = 5, -- 초당
		stamina = 0, staminaRegen = 0, staminaDelay = 0,
		dodgeCd = 4, dodgeStamina = 0, basicStamina = 0,
		sprintMult = 1.35, sprintDrain = 0,
	},
	soul_stamina = {
		label = "영혼력+기력",
		soulRegen = 2.5,
		stamina = 100, staminaRegen = 22, staminaDelay = 0.8,
		dodgeCd = 0.6, dodgeStamina = 30, basicStamina = 4,
		sprintMult = 1.35, sprintDrain = 14, -- 달리기(Ctrl 누르는 동안): 이동 속도 배수, 초당 기력 소모
	},
}

function Combat.mode(name: string?)
	return Combat.MODES[name or Combat.DEFAULT_MODE] or Combat.MODES[Combat.DEFAULT_MODE]
end

function Combat.currentModeName(): string
	local n = Workspace:GetAttribute("ResourceMode")
	if type(n) == "string" and Combat.MODES[n] then
		return n
	end
	return Combat.DEFAULT_MODE
end

-- 기본 공격 간격(초), 콤보가 끊기는 시간, 근접 부채꼴 반각(도), 투사체 속도
Combat.ATTACK_INTERVAL = { Warrior = 0.55, Mage = 0.6, Archer = 0.5, Rogue = 0.38 }
Combat.COMBO_RESET = 1.1
Combat.MELEE_HALF_ANGLE = 65
Combat.BASIC_PROJECTILE_SPEED = 90
Combat.RANK_DAMAGE_PER_RANK = 0.12 -- 랭크당 스킬 피해 +12%

-- 프로토타입에서 동작하는 스킬 (Lv 1·3·6 해금 스킬 직업당 3개). 나머지는 「준비 중」
Combat.IMPLEMENTED_SKILLS = {
	W_Charge = true, W_Taunt = true, W_Whirl = true,
	M_Fireball = true, M_FrostRing = true, M_Blink = true,
	A_Pierce = true, A_Rain = true, A_Leap = true,
	R_Shadow = true, R_Poison = true, R_Smoke = true,
}

-- 직업별 보정 (체력·방어·영혼력 배수, 치명타 확률)
Combat.JOB_MOD = {
	Warrior = { hp = 1.25, def = 1.2, soul = 0.8, crit = 0.05 },
	Mage = { hp = 0.85, def = 0.8, soul = 1.5, crit = 0.05 },
	Archer = { hp = 0.95, def = 0.9, soul = 1.0, crit = 0.10 },
	Rogue = { hp = 0.9, def = 0.9, soul = 1.0, crit = 0.15 },
}

-- 레벨·직업·종족으로 전투 스탯 계산 (정수·장비 스탯은 나중에 여기에 더한다)
function Combat.stats(level: number, jobId: string, raceId: string)
	local job = Combat.JOB_MOD[jobId] or Combat.JOB_MOD.Warrior
	local race = Races.list[raceId]
	local b = race and race.bonus or {}
	return {
		maxHp = (120 + 14 * level) * job.hp * (1 + (b.maxHp or 0)),
		atk = (12 + 3 * level) * (1 + (b.strength or 0)),
		def = (5 + 1.5 * level) * job.def * (1 + (b.defense or 0)),
		soulMax = (60 + 4 * level) * job.soul * (1 + (b.soulPower or 0)),
		crit = job.crit,
		critDmg = 1.5,
		critArmorPen = b.critArmorPen or 0,
		elemental = 1 + (b.elementalDamage or 0),
		moveSpeed = 16 * (1 + (b.moveSpeed or 0)),
	}
end

-- 플레이어가 받는 피해: raw * 60 / (60 + 방어)
Combat.PLAYER_DEF_K = 60
-- 몬스터가 받는 피해: raw * 100 / (100 + 방어)
Combat.MONSTER_DEF_K = 100

return Combat
