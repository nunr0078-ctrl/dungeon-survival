-- 거래소(페릭스 로웰) 규칙 (7단계, 12-11 사용자 확정)
--   시안 A(왼쪽 분류 + 오른쪽 줄 목록) · 값 정해 올리기(먼저 사는 사람이 가져감) · 수수료 7% · 모든 서버 통합
--   올릴 수 있는 것: 1:1 거래와 같음(흡수 전 정수 · 장비 · 넘버스 · 희귀 보물 · 마석 · 장비 소재 · 균열석) / 소모품 불가
--   설계값(바꿀 수 있음): 올린 뒤 48시간 · 한 사람 10개까지 · 100 G 이상 · Lv 10부터 · 마을에서만
--   팔린 돈(수수료 뺀 값)과 기간이 끝난 물건은 「보관함」에서 찾는다(접속 안 해 있어도 팔림)
local Equipment = require(script.Parent.Equipment)
local Materials = require(script.Parent.Materials)
local Treasures = require(script.Parent.Treasures)
local Items = require(script.Parent.Items)
local Essences = require(script.Parent.Essences)
local Manastones = require(script.Parent.Manastones)

local Market = {}

Market.FEE = 0.07
Market.DURATION = 48 * 3600
Market.MAX_LISTINGS = 10
Market.MIN_PRICE = 100
Market.MAX_PRICE = 2000000000
Market.MIN_LEVEL = 10
Market.PAGE = 120 -- 한 번에 보여 주는 매물 수

Market.CATEGORIES = {
	{ id = "all", name = "전체" },
	{ id = "weapon", name = "무기" },
	{ id = "armor", name = "방어구" },
	{ id = "acc", name = "장신구" },
	{ id = "numbers", name = "넘버스" },
	{ id = "ess", name = "정수" },
	{ id = "stone", name = "마석" },
	{ id = "mat", name = "소재" },
	{ id = "treasure", name = "희귀 보물" },
}

Market.VIP_FEE = 0.03 -- VIP(12-11 8단계): 올릴 때 VIP 면 그 매물은 3%

-- 팔린 값에서 수수료 떼고 받는 돈(fee: 매물에 적힌 수수료, 없으면 7%)
function Market.payout(price: number, fee: number?): number
	return math.floor(price * (1 - (fee or Market.FEE)))
end

-- 한 줄(거래 줄과 같은 꼴: {k, it|ess|id|g, n}) → 분류
function Market.category(line): string
	if line.k == "gear" then
		local it = line.it or {}
		if it.numbers then
			return "numbers"
		elseif it.slot == "weapon" then
			return "weapon"
		elseif it.slot == "ring" then
			return "acc"
		end
		return "armor"
	elseif line.k == "ess" then
		return "ess"
	elseif line.k == "stone" then
		return "stone"
	elseif Treasures.list[line.id or ""] then
		return "treasure"
	end
	return "mat"
end

-- 검색·목록용 이름
function Market.name(line): string
	if line.k == "gear" and line.it then
		return Equipment.displayName(line.it) .. (if (line.it.level or 0) > 0 then " +" .. line.it.level else "")
	elseif line.k == "ess" and line.ess then
		local def = Essences.list[line.ess.id]
		return (def and def.name or "?") .. "의 정수"
	elseif line.k == "stone" then
		return Manastones.name(line.g) .. " ×" .. (line.n or 1)
	end
	local mid = Materials.fromItemId(line.id or "")
	local nm = if mid then Materials.list[mid].name else Items.name(line.id or "")
	return nm .. " ×" .. (line.n or 1)
end

return Market
