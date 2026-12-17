-- 정수 강화(12-16 밤 사용자 확정) — 신전 사제 아델린. 원작엔 없는 시스템이라 원작 분위기에 맞춰 만든 것(제2원칙)
--   · 최대 +10, 확률 「초극악」: 60 / 40 / 25 / 15 / 10 / 5 / 2.5 / 1.2 / 0.8 / 0.5 %
--   · +6부터 실패하면 정수 파괴(사용자: 「높은 단계에서 실패하면 무조건 파괴 — 그래야 정수가 희귀해진다」). +5까지는 실패해도 그대로
--   · 단계마다 정수 스탯 +5%(+10 = 1.5배), 정수 액티브 위력 +2%(+10 = +20%)
--   · 정수 강화 확률 상승권 = 그 단계 확률 × 1.5 · 정수 강화 보호권 = 실패해도 파괴만 막음(둘 다 영혼석 상점, 1회용)
--   · 비용: 골드 + 그 정수 등급의 마석. 비싼(높은 등급) 정수일수록 같은 정수가 일찍부터 재료로 붙는다
--   · 정수를 지우면 강화도 함께 사라진다(강화 단계는 흡수한 정수 칸에 붙어 있음)
-- 값(골드·마석 개수)은 임시 — 밸런스 때 다시
local EssenceEnh = {}

EssenceEnh.MAX = 10
EssenceEnh.RATE = { 60, 40, 25, 15, 10, 5, 2.5, 1.2, 0.8, 0.5 } -- [목표 단계] 성공 %
EssenceEnh.BREAK_FROM = 6 -- 이 단계 이상을 노리다 실패하면 파괴
EssenceEnh.STAT_PER = 0.05
EssenceEnh.SKILL_PER = 0.02
EssenceEnh.UP_MULT = 1.5

-- 1단계당 골드(정수 등급별, 목표 단계를 곱함) — 12-17 재화 기준(docs/ECONOMY.md): 그 정수가 나오는 구간 30분치(Economy.GRADE_HOUR ÷ 2)
EssenceEnh.GOLD = { [9] = 50000, [8] = 75000, [7] = 125000, [6] = 200000, [5] = 350000, [4] = 550000, [3] = 750000, [2] = 1000000, [1] = 1250000 }
EssenceEnh.STONE_BASE = 3 -- 마석 개수 = 3 × 목표 단계^1.3 (그 정수 등급 마석)
-- 같은 정수 1개가 재료로 붙기 시작하는 단계: 5등급 이상(비싼 정수)은 +4부터, 나머지는 +6부터
EssenceEnh.DUPE_FROM_HIGH = 4
EssenceEnh.DUPE_FROM_LOW = 6

export type Cost = { gold: number, stoneGrade: number, stones: number, dupe: boolean }

function EssenceEnh.cost(grade: number, target: number): Cost
	grade = math.clamp(grade or 9, 1, 9)
	return {
		gold = (EssenceEnh.GOLD[grade] or 20000) * target,
		stoneGrade = grade,
		stones = math.ceil(EssenceEnh.STONE_BASE * target ^ 1.3),
		dupe = target >= (if grade <= 5 then EssenceEnh.DUPE_FROM_HIGH else EssenceEnh.DUPE_FROM_LOW),
	}
end

-- 성공 % (상승권이면 × 1.5)
function EssenceEnh.rate(target: number, up: boolean?): number
	local r = EssenceEnh.RATE[target] or 0
	if up then
		r *= EssenceEnh.UP_MULT
	end
	return math.min(100, r)
end

function EssenceEnh.breaks(target: number): boolean
	return target >= EssenceEnh.BREAK_FROM
end

function EssenceEnh.statMult(lv: number?): number
	return 1 + EssenceEnh.STAT_PER * (lv or 0)
end

function EssenceEnh.skillMult(lv: number?): number
	return 1 + EssenceEnh.SKILL_PER * (lv or 0)
end

-- 강화된 스탯 값: 좋은 쪽(+)만 커진다 — 마이너스 스탯은 그대로
function EssenceEnh.scale(v: number, lv: number?): number
	if not lv or lv <= 0 or v <= 0 then
		return v
	end
	return math.floor(v * EssenceEnh.statMult(lv) + 0.5)
end

-- 확률 글자(0.5% 같은 소수도 보이게)
function EssenceEnh.pct(r: number): string
	if r >= 10 or r == math.floor(r) then
		return string.format("%d%%", math.floor(r + 0.5))
	end
	return (string.format("%.2f", r):gsub("0+$", ""):gsub("%.$", "")) .. "%"
end

return EssenceEnh
