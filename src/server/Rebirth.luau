-- 회귀 규칙(기획서 「스탯·성장」 탭, 12-02 확정). 회귀 기능 자체는 9단계에서 붙이고, 지킬 규칙만 먼저 코드로 둔다.
--   초기화: 레벨(→1)·경험치·레벨 몫 영혼력(레벨에서 계산되므로 자동)·배운 직업 스킬(포인트가 레벨에서 나오므로 처음 스킬만 남김)
--   유지:   종족·종족 기본값, 정수(흡수한 것 전부)·열린 정수 칸, 업적·종족 강화 스탯, 장비·골드·마석, 직업
--   회귀 보너스(누적): 1 경험치 +5% / 2 행운 +5% / 3 정수 드롭률 +5% / 4 전 스탯 +5% / 5 정수 공명(정수 스탯 +10%)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)

local Rebirth = {}

-- 최대 레벨에 닿았고 회귀 단계가 남았나
function Rebirth.canRebirth(d): boolean
	return (d.rebirth or 0) < Progression.MAX_REBIRTH and d.level >= Progression.maxLevel(d.rebirth or 0)
end

-- 저장 데이터에 회귀를 적용(검사는 canRebirth로 먼저)
function Rebirth.apply(d)
	d.essenceSlotMax = math.max(d.essenceSlotMax or 1, Progression.essenceSlots(d.level)) -- 열린 칸은 유지
	d.rebirth = (d.rebirth or 0) + 1
	d.level = 1
	d.exp = 0
	-- 직업 스킬: 처음 스킬 1랭크만 남기고, 스킬 바엔 정수 액티브만 그대로 둔다
	local starter = d.job ~= "" and Jobs.starterSkill(d.job) or nil
	d.skills = {}
	if starter then
		d.skills[starter.id] = 1
	end
	local bar = {}
	for i = 1, Progression.SKILL_BAR_SLOTS do
		local id = d.skillBar[i]
		if id and (Essences.getActive(id) or string.sub(id, 1, 3) == "RC_" or (starter and id == starter.id)) then -- RC_: 종족 액티브(종족 강화는 회귀해도 유지)
			bar[i] = id
		end
	end
	d.skillBar = bar
	-- 유지: d.race, d.stats.race/ach/raceEnh, d.raceEnh, d.essences, d.essenceInv, d.gold, d.manastones, d.items, d.job
	return d
end

return Rebirth
