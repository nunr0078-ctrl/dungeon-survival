-- 출석 선물 7일(12-23 사용자 확정: 모양 B 「일곱 칸 띠」, 퀘스트 창 안 탭)
--   하루 하나, 아침 6시(한국 시간)에 다음 칸 · 하루 빠져도 1일로 돌아가지 않고 이어짐 · 7일을 채우면 다시 1일부터
--   한 주 값어치 = 영혼석 30 + 상승권(195) ≈ 영혼석 225개(약 700원). 상자(Config/DailyBox)가 짠 대신 이쪽은 확정(docs/ECONOMY.md 6장)
-- 저장: d.attend = { n = 이번 바퀴에 받은 날 수(0~7), day = 마지막으로 받은 날 번호 } · 화면: 속성 "Attend" = JSON { n, ready }
local Economy = require(script.Parent.Economy)
local Manastones = require(script.Parent.Manastones)

local Attendance = {}
Attendance.DAYS = 7

local function comma(n: number): string
	local out = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function gold(level: number, hours: number)
	local n = Economy.goldPack(level, hours)
	return { gold = n, icon = "coin", name = "골드 " .. comma(n) }
end

-- 레벨에 맞춘 일곱 칸: { name, icon, gold? · soul? · item = { id, n }? · stone = { 등급, n }? }
function Attendance.gifts(level: number)
	level = math.max(1, level or 1)
	local g = math.clamp(10 - math.clamp(math.ceil(level / 5), 1, 10), 1, 9) -- 내 구간 층에서 나오는 마석(5레벨마다 한 층)
	return {
		gold(level, 1 / 6),
		{ stone = { g, 10 }, icon = "stone_" .. g, name = Manastones.name(g) .. " 10개" },
		{ soul = 10, icon = "gem", name = "영혼석 10개" },
		{ item = { "hp_potion", 5 }, icon = "hp_potion", name = "하급 회복 물약 5개" },
		gold(level, 1 / 3),
		{ soul = 20, icon = "gem", name = "영혼석 20개" },
		{ item = { "enhance_up_ticket", 1 }, icon = "enhance_up_ticket", name = "강화 확률 상승권" },
	}
end

return Attendance
