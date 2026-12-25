-- 마석 등급(12-05): 원작처럼 마석은 그 몬스터 등급을 따라간다(9등급 마석 20스톤, 8등급 100스톤 — 등급이 높을수록 크고 비싸다).
-- 저장: d.manastones = { ["9"] = 개수, ... } (저장소에 넣기 좋게 글자 키). 화면은 속성 "Manastone9"~"Manastone1"과 합계 "Manastone"을 읽는다.
-- 비용은 장비 단계에 맞는 등급으로만 낸다 — 윗등급으로 대신 낼 수 없다(12-05 사용자 확정).
local Manastones = {}

Manastones.GRADES = { 9, 8, 7, 6, 5, 4, 3, 2, 1 }

-- 상점 판매가(개당 골드) — 임시. 재화 가치는 나중에 다시 잡는다(12-05 사용자)
-- 12-23 드롭률을 올린 만큼 9~4등급 값을 내림(한 마리당 기대 골드는 예전과 거의 같다)
Manastones.PRICE = { [9] = 300, [8] = 1000, [7] = 2200, [6] = 4000, [5] = 7000, [4] = 12000, [3] = 20000, [2] = 32500, [1] = 50000 }

-- 한 번 떨굴 때 개수: 일반 1, 정예 2, 보스(수호자·층 보스) 3~5
Manastones.DROP = { normal = { 1, 1 }, elite = { 2, 2 }, boss = { 3, 5 } }

-- 장비 단계 → 쓰는 마석 등급(그 단계 소재를 주는 몬스터 등급에 맞춤). 넘버스 = 2등급
Manastones.TIER_GRADE = { 9, 8, 7, 6, 4, 2 }
Manastones.NUMBERS_GRADE = 2

function Manastones.key(g: number): string
	return tostring(g)
end

function Manastones.name(g: number): string
	return g .. "등급 마석"
end

function Manastones.attr(g: number): string
	return "Manastone" .. g
end

function Manastones.forTier(tier: number?, numbers: boolean?): number
	if numbers then
		return Manastones.NUMBERS_GRADE
	end
	return Manastones.TIER_GRADE[tier or 1] or 9
end

-- 강화 전용(12-23 사용자 「높아질수록 높은 등급 마석이 들어가는 식으로」): 지금 강화 수에 따라 쓰는 마석 등급
--   +1~+5 = 그 단계 등급 · +6~+10 = 한 등급 위 · +11~+15 = 두 등급 위. 넘버스는 그대로 2등급
function Manastones.forEnhance(tier: number?, level: number, numbers: boolean?): number
	local g = Manastones.forTier(tier, numbers)
	if numbers then
		return g
	end
	return math.max(1, g - (if level >= 10 then 2 elseif level >= 5 then 1 else 0))
end

function Manastones.count(d, g: number): number
	return (d and d.manastones and d.manastones[tostring(g)]) or 0
end

function Manastones.add(d, g: number, n: number)
	d.manastones = d.manastones or {}
	local k = tostring(g)
	d.manastones[k] = (d.manastones[k] or 0) + n
	if d.manastones[k] <= 0 then
		d.manastones[k] = nil
	end
end

-- 딱 그 등급에서만 뺀다. 모자라면 아무것도 안 빼고 false
function Manastones.take(d, g: number, n: number): boolean
	if Manastones.count(d, g) < n then
		return false
	end
	Manastones.add(d, g, -n)
	return true
end

-- 표 { [등급] = 개수 } 의 합계 개수·골드 값
function Manastones.sum(t): (number, number)
	local n, gold = 0, 0
	for k, c in t or {} do
		local g = tonumber(k) or 9
		n += c
		gold += c * (Manastones.PRICE[g] or 0)
	end
	return n, gold
end

-- 표를 "7등급 3 · 9등급 5"처럼(높은 등급 먼저)
function Manastones.format(t): string
	local parts = {}
	for _, g in Manastones.GRADES do
		local c = t and (t[tostring(g)] or t[g]) or 0
		if c > 0 then
			table.insert(parts, 1, string.format("%d등급 %d", g, c))
		end
	end
	return table.concat(parts, " · ")
end

-- 좁은 자리(창 제목 줄)용: 가진 등급이 넷을 넘으면 높은 셋만 적고 나머지는 「외 n가지」(12-25: 아홉 등급을 다 적으면 제목을 덮고 창 밖으로 나갔다)
function Manastones.short(t): string
	local list = {}
	for _, g in Manastones.GRADES do
		local c = t and (t[tostring(g)] or t[g]) or 0
		if c > 0 then
			table.insert(list, 1, string.format("%d등급 %d", g, c))
		end
	end
	if #list <= 4 then
		return table.concat(list, " · ")
	end
	return table.concat(list, " · ", 1, 3) .. string.format(" 외 %d가지", #list - 3)
end

-- 화면이 읽는 가진 수(속성 이름 → 개수)
function Manastones.held(player: Player): { [number]: number }
	local t = {}
	for _, g in Manastones.GRADES do
		local c = player:GetAttribute(Manastones.attr(g)) or 0
		if c > 0 then
			t[g] = c
		end
	end
	return t
end

return Manastones
