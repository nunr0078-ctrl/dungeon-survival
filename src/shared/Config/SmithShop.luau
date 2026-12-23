-- 대장간 장비 판매(12-23 사용자 확정: 「1단계는 계속 팔고 2단계는 2~3개 바꿔가며」)
--   1단계 = 모든 종류를 늘 판다 · 2단계 = 매일 아침 6시(오늘의 목표와 같은 때)에 바뀌는 3개(무기 하나 · 방어구 하나 · 아무거나 하나), 모든 서버가 같음
--   파는 장비는 옵션 없음(반지만 옵션 1개) — 옵션 붙은 건 제작·정예·보스에서. 가격은 docs/ECONOMY.md
local Equipment = require(script.Parent.Equipment)
local Daily = require(script.Parent.Daily)

local SmithShop = {}

SmithShop.DAILY = 3
-- 부위별 값(1단계). 한 벌 다 맞추면 약 8만 G = 1층 한 시간 사냥 / 2단계는 ×12(약 95만 G = 4~5층 두세 시간)
SmithShop.PRICE = { weapon = 15000, shield = 10000, armor = 12000, helm = 8000, gloves = 8000, legs = 8000, boots = 8000, ring = 10000 }
SmithShop.TIER_MULT = { 1, 12 }

local WEAPON_ORDER = { "sword", "mace", "spear", "dagger", "bow", "staff" }
local ARMOR_ORDER = { "helm", "armor", "gloves", "legs", "boots" }

local cache = {}
-- 그 단계에서 만들 수 있는 모든 종류: { key, tier, slot, kind, heavy, price }
function SmithShop.all(tier: number)
	if cache[tier] then
		return cache[tier]
	end
	local out = {}
	local function add(slot: string, kind: string?, heavy: boolean?)
		table.insert(out, {
			key = string.format("%d:%s:%s", tier, slot, kind or (if heavy == nil then "-" elseif heavy then "h" else "l")),
			tier = tier, slot = slot, kind = kind, heavy = heavy, price = SmithShop.PRICE[slot] * (SmithShop.TIER_MULT[tier] or 1),
		})
	end
	for _, k in WEAPON_ORDER do
		add("weapon", k)
	end
	add("shield")
	for _, heavy in { true, false } do
		for _, s in ARMOR_ORDER do
			add(s, nil, heavy)
		end
	end
	add("ring")
	cache[tier] = out
	return out
end

-- 오늘 파는 2단계(날짜로 정해짐 — 서버·클라가 같은 답)
function SmithShop.today(t: number)
	local rng = Random.new(Daily.dayOf(t) * 6151 + 17)
	local weapons, armors, rest = {}, {}, {}
	for _, e in SmithShop.all(2) do
		table.insert(if e.slot == "weapon" then weapons elseif e.slot == "shield" or e.slot == "ring" then rest else armors, e)
	end
	local out = { weapons[rng:NextInteger(1, #weapons)], armors[rng:NextInteger(1, #armors)] }
	local pool = {}
	for _, l in { weapons, armors, rest } do
		for _, e in l do
			if e ~= out[1] and e ~= out[2] then
				table.insert(pool, e)
			end
		end
	end
	while #out < SmithShop.DAILY and #pool > 0 do
		table.insert(out, table.remove(pool, rng:NextInteger(1, #pool)))
	end
	return out
end

-- 지금 살 수 있는 물건이면 그 칸
function SmithShop.find(key: any, t: number)
	for _, l in { SmithShop.all(1), SmithShop.today(t) } do
		for _, e in l do
			if e.key == key then
				return e
			end
		end
	end
	return nil
end

-- 장비 한 개로(화면 미리보기·서버 판매 공용). 반지 옵션은 살 때 정해지므로 미리보기엔 없음
function SmithShop.item(e, rng: Random?)
	local it = Equipment.roll(rng or Random.new(1), e.slot, e.tier, e.kind, e.heavy)
	if e.slot ~= "ring" or not rng then
		it.opts = {}
	end
	return it
end

return SmithShop
