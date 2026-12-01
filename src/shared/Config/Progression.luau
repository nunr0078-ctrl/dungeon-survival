-- 레벨·회귀·스킬 포인트·정수 칸 규칙 (기획서 확정본 기준, 경험치 곡선은 임시값)
local Progression = {}

Progression.BASE_MAX_LEVEL = 50
Progression.LEVEL_PER_REBIRTH = 10
Progression.MAX_REBIRTH = 5
Progression.SKILL_MAX_RANK = 5

-- 회귀 보너스(누적)
Progression.REBIRTH_BONUS = {
	[1] = { exp = 0.05 },
	[2] = { luck = 0.05 },
	[3] = { essenceDrop = 0.05 },
	[4] = { allStats = 0.05 },
	[5] = { essenceResonance = 0.10 }, -- 흡수한 정수 스탯 +10% + 칭호·치장
}

function Progression.maxLevel(rebirth: number): number
	return Progression.BASE_MAX_LEVEL + Progression.LEVEL_PER_REBIRTH * math.clamp(rebirth, 0, Progression.MAX_REBIRTH)
end

-- 다음 레벨까지 필요한 경험치 (임시 곡선, 1층 프로토타입에서 조정)
function Progression.expToNext(level: number): number
	return math.floor(40 * level ^ 1.6 + 60)
end

-- 시작 1포인트 + 2레벨마다 1포인트 (Lv 50 = 26, Lv 100 = 51)
function Progression.skillPoints(level: number): number
	return 1 + math.floor(level / 2)
end

-- 정수 칸: Lv 1에 1칸, Lv 20에 2칸, Lv 40에 3칸 (최대 3칸 고정)
function Progression.essenceSlots(level: number): number
	if level >= 40 then
		return 3
	elseif level >= 20 then
		return 2
	end
	return 1
end

Progression.SKILL_BAR_SLOTS = 6

return Progression
