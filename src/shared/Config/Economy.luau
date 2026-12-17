-- 재화 가치 기준(12-17 사용자 「골드가 현금 얼마 가치인지부터 생각하고 처음부터 다시」 — Claude 가 적정가로 정함, docs/ECONOMY.md)
--   기준: 1시간 사냥 = 250R(약 4,000원) = 영혼석 1,250개
--   골드는 구간마다 시간당 수입이 15배 넘게 달라서(초반 10만 · 후반 200만), 골드로 매기는 값은 「그 구간 몇 시간치」로 정한다
--   · 레벨 → 시간당 골드(GOLD_HOUR): 영혼석 상점 골드 주머니(내 레벨 기준)
--   · 정수 등급 → 시간당 골드(GRADE_HOUR): 정수 지우기·정수 강화 골드
--   시간당 골드는 드롭 표로 계산한 값(마석 + 희귀 보물, 한 바퀴 다 잡았을 때) — 실제 플레이로 재면 고친다
local Economy = {}

Economy.HOUR_ROBUX = 250
Economy.HOUR_STONES = 1250 -- 1R = 영혼석 5개(Shop.STONE_PER_ROBUX)

-- 레벨별 시간당 골드(사이는 직선으로 잇는다). 1~3층 Lv 1~15 · 4~7층 Lv 15~35 · 8~10층 Lv 35~50 · 하드(보상 ×1.5) Lv 50~
Economy.GOLD_HOUR = {
	{ 1, 80000 }, { 10, 150000 }, { 20, 400000 }, { 30, 800000 }, { 40, 1500000 }, { 50, 2000000 }, { 70, 2600000 }, { 100, 3200000 },
}

function Economy.goldPerHour(level: number): number
	local t = Economy.GOLD_HOUR
	level = math.clamp(level or 1, t[1][1], t[#t][1])
	for i = 2, #t do
		local a, b = t[i - 1], t[i]
		if level <= b[1] then
			local k = (level - a[1]) / (b[1] - a[1])
			return a[2] + (b[2] - a[2]) * k
		end
	end
	return t[#t][2]
end

-- 정수 등급별 그 정수가 나오는 구간의 시간당 골드
Economy.GRADE_HOUR = { [9] = 100000, [8] = 150000, [7] = 250000, [6] = 400000, [5] = 700000, [4] = 1100000, [3] = 1500000, [2] = 2000000, [1] = 2500000 }

-- 보기 좋게 내림(앞 두 자리만 남김: 1,234,567 → 1,200,000)
function Economy.round(n: number): number
	n = math.floor(n)
	if n < 100 then
		return n
	end
	local p = 10 ^ (math.floor(math.log10(n)) - 1)
	return math.floor(n / p) * p
end

-- 영혼석 상점 골드 주머니: hours 시간치(덤 bonus 포함) — 내 레벨 기준
function Economy.goldPack(level: number, hours: number, bonus: number?): number
	return Economy.round(Economy.goldPerHour(level) * hours * (1 + (bonus or 0)))
end

return Economy
