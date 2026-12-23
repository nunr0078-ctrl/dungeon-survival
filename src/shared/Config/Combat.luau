-- 전투 공통 수치 (프로토타입 임시값 — 플레이해 보며 조정)
local Workspace = game:GetService("Workspace")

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
		sprintMult = 1.55, sprintDrain = 0,
	},
	soul_stamina = {
		label = "영혼력+기력",
		soulRegen = 2.5,
		stamina = 100, staminaRegen = 22, staminaDelay = 0.8,
		dodgeCd = 0.6, dodgeStamina = 30, basicStamina = 4,
		sprintMult = 1.55, sprintDrain = 14, -- 12-23 「달리기가 답답하다」: 기본 15 → 17(StatCalc), ×1.35 → ×1.55 (초당 20 → 26칸) · 달리기(Ctrl 누르는 동안): 이동 속도 배수, 초당 기력 소모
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
Combat.ATTACK_INTERVAL = { Warrior = 0.45, Mage = 0.42, Archer = 0.42, Rogue = 0.32 } -- 12-12 사용자 「공격 속도 너무 느려 답답」: 약 18% 빠르게(전사 0.55→0.45). 이전: -- 12-04 1층 밸런스: 마법사 0.6 → 0.5(Lv1 기본 공격 DPS가 다른 직업보다 약 30% 낮았음)
Combat.COMBO_RESET = 1.1
-- 궁수 꾹 누르기(12-23 사용자 「궁수면 좌클릭 꾹 누르면 차징도 되고」, 최대 250% 는 Jobs 설명에 원래 있던 값)
--   HOLD 초 넘게 누르면 당기기 시작 → full 초에 가득(민첩성 공격 속도만큼 빨라짐) → 놓으면 발사. 톡 누르면 지금처럼 한 발
--   피해 min → max 배, 가득이면 꿰뚫음 · 당기는 동안 걸음 ×walk · 쏜 뒤 after 초 쉼
Combat.CHARGE = { HOLD = 0.24, full = 1.0, min = 1.0, max = 2.5, walk = 0.55, after = 0.28, speed = 1.5, range = 1.25 }
-- 무기 종류별 근접 기본 공격 모양(12-04). 사거리 배수는 Equipment.WEAPONS.reach, 속도는 .speed
--   장검: 앞쪽 부채꼴(기본)
--   철퇴: 더 넓게 휩쓸고 맞은 적을 살짝 밀침, 마무리 일격은 앞쪽 땅을 내리쳐 주변까지 충격파
--   창:   좁고 길게 찌르기(한 줄의 적 전부 관통), 마무리 일격은 더 멀리
--   단검: 부채꼴은 좁지만 빠름(속도는 무기 수치), 뒤에서 찌르면 피해 +30%
Combat.WEAPON_BASIC = {
	sword = { half = 65 },
	mace = { half = 85, push = 2, finisherShock = { radius = 6, mult = 0.6, push = 6 } },
	shield = { half = 55, push = 6, finisherShock = { radius = 7, mult = 0.5, push = 9 } }, -- 12-16 방패로 치기: 가깝고 넓게 밀쳐 냄, 마무리는 땅을 찍어 둘레까지
	spear = { half = 46, finisherHalf = 18, finisherReach = 1.25 }, -- 12-16: 1·2타는 크게 휩쓸기(장검보다 좁고 길게), 마무리만 좁고 길게 꿰뚫기(사용자 확인)
	dagger = { half = 55, backstab = 1.3 },
}
Combat.BASIC_PROJECTILE_SPEED = 90
Combat.RANK_DAMAGE_PER_RANK = 0.12 -- 랭크당 스킬 피해 +12%

-- 프로토타입에서 동작하는 스킬 (Lv 1·3·6 해금 스킬 직업당 3개). 나머지는 「준비 중」
Combat.IMPLEMENTED_SKILLS = {
	W_Charge = true, W_Taunt = true, W_Bash = true, W_Whirl = true, W_Chain = true, W_Block = true,
	W_Quake = true, W_Rally = true, W_Unyield = true,
	M_Fireball = true, M_FrostRing = true, M_Blink = true, M_FireWall = true, M_Chain = true, M_Gravity = true,
	M_Shield = true, M_Beam = true, M_Meteor = true,
	A_Pierce = true, A_Rain = true, A_Leap = true, A_Frost = true, A_Trap = true, A_Scatter = true,
	A_Mark = true, A_Hawk = true, A_Storm = true,
	R_Shadow = true, R_Poison = true, R_Smoke = true, R_Shuriken = true, R_Stealth = true, R_Hamstring = true,
	R_Blades = true, R_Clone = true, R_Vital = true,
}

-- 직업별 보정 (체력·방어·영혼력 배수, 기본 치명타 확률) — StatCalc 가 세부 스탯 계산 뒤에 곱한다
Combat.JOB_MOD = {
	Warrior = { hp = 1.25, def = 1.2, soul = 0.8, crit = 0.05 },
	Mage = { hp = 0.85, def = 0.8, soul = 1.5, crit = 0.05 },
	Archer = { hp = 0.95, def = 0.9, soul = 1.0, crit = 0.10 },
	Rogue = { hp = 0.9, def = 0.9, soul = 1.0, crit = 0.15 },
	None = { hp = 1.0, def = 1.0, soul = 1.0, crit = 0.05 }, -- 12-16 밤: 전직 전(직업 없음) — 달리기·구르기만 쓰므로 보통 수치
}

-- 전투 수치(체력·공격·방어·영혼력…)는 세부 스탯에서 계산한다 → ReplicatedStorage.Shared.StatCalc (12-02)

-- 플레이어가 받는 피해: raw * 60 / (60 + 방어)
Combat.PLAYER_DEF_K = 60
-- 몬스터가 받는 피해: raw * 100 / (100 + 방어)
Combat.MONSTER_DEF_K = 100

return Combat
