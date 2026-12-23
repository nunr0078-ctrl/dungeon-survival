-- 오늘의 목표 상자(12-23 사용자 확정 「오케이 저거 코드로 정리해서 넣어 둬」) — 오늘의 목표 셋을 다 끝내면 하루에 하나
--   뜻: 골드·소재가 꽝, 영혼석·강화권은 희귀, 맨 위 둘만 극악(0.1% · 0.05%).
--       하루 하나라 강화권까지 0.1%면 평균 1,000일 → 가운데 칸(2주 · 40일에 한 번)을 둬서 매일 열 맛이 나게
--   값어치: 상점 값으로 하루 평균 영혼석 약 11개(≈ 34원) — 강화권 판매를 해치지 않음(docs/ECONOMY.md 6장)
--   상자는 가방에 들어오고 마을에서만 연다 — 연출은 client/BoxClient
local Economy = require(script.Parent.Economy)
local Manastones = require(script.Parent.Manastones)
local Materials = require(script.Parent.Materials)

local DailyBox = {}

DailyBox.TOTAL = 100000 -- 확률 합(1 = 0.001%)
DailyBox.OPEN_AT = { [0] = 1.45, [1] = 1.65, [2] = 2.0, [3] = 2.6 } -- 등급별 「팡」 하는 시각(초) — 연출과 지급이 같이 씀
DailyBox.JUNK_HOURS = 1 / 6 -- 꽝 = 내 레벨 사냥 10분치

-- w = 확률(÷ 1,000 = %) · tier: 0 꽝 · 1 가끔 · 2 희귀 · 3 극악
DailyBox.list = {
	{ id = "soul1000", name = "영혼석 1,000개", w = 50, tier = 3, soul = 1000 },
	{ id = "essGuard", name = "정수 강화 보호권", w = 100, tier = 3, item = "ess_enh_guard_ticket" },
	{ id = "essUp", name = "정수 강화 확률 상승권", w = 500, tier = 2, item = "ess_enh_up_ticket" },
	{ id = "guard", name = "강화 보호권", w = 1000, tier = 2, item = "enhance_guard_ticket" },
	{ id = "up", name = "강화 확률 상승권", w = 1500, tier = 2, item = "enhance_up_ticket" },
	{ id = "soul30", name = "영혼석 30개", w = 7000, tier = 1, soul = 30 },
	{ id = "mat", name = "소재 · 마석", w = 39850, tier = 0 },
	{ id = "gold", name = "골드", w = 50000, tier = 0 },
}

do -- 확률 합이 어긋나면 바로 알게
	local sum = 0
	for _, e in DailyBox.list do
		sum += e.w
	end
	assert(sum == DailyBox.TOTAL, "[DailyBox] 확률 합 " .. sum)
end

-- 「0.05%」 · 「7%」
function DailyBox.percent(e): string
	local s = string.format("%.3f", e.w / DailyBox.TOTAL * 100)
	s = s:gsub("0+$", ""):gsub("%.$", "")
	return s .. "%"
end

function DailyBox.pick(rng: Random)
	local r = rng:NextInteger(1, DailyBox.TOTAL)
	for _, e in DailyBox.list do
		r -= e.w
		if r <= 0 then
			return e
		end
	end
	return DailyBox.list[#DailyBox.list]
end

-- 뽑힌 칸 → 실제로 줄 것 { id, tier, text, gold?, soul?, item?, mat? = { id, n }, stone? = { 등급, n } }
function DailyBox.reward(e, level: number, rng: Random)
	local out = { id = e.id, tier = e.tier, text = e.name, soul = e.soul, item = e.item }
	if e.id == "gold" then
		out.gold = Economy.goldPack(level, DailyBox.JUNK_HOURS)
		out.text = nil -- 글은 화면에서 숫자로
	elseif e.id == "mat" then
		local value = Economy.goldPerHour(level) * DailyBox.JUNK_HOURS
		local floor = math.clamp(math.ceil(level / 5), 1, 10) -- 일반 던전은 5레벨마다 한 층
		if rng:NextNumber() < 0.5 then
			local g = math.clamp(10 - floor, 1, 9)
			out.stone = { g, math.clamp(math.floor(value / Manastones.PRICE[g]), 5, 60) }
			out.text = string.format("%s %d개", Manastones.name(g), out.stone[2])
		else
			local tier = math.clamp(math.ceil(floor / 2), 1, 5)
			local pool = {}
			for id, m in Materials.list do
				if m.tier == tier and #(m.from or {}) > 0 then
					table.insert(pool, id)
				end
			end
			table.sort(pool)
			local id = pool[rng:NextInteger(1, #pool)]
			out.mat = { id, math.clamp(math.floor(value / math.max(1, Materials.PRICE[tier])), 3, 15) }
			out.text = string.format("%s %d개", Materials.list[id].name, out.mat[2])
		end
	end
	return out
end

return DailyBox
