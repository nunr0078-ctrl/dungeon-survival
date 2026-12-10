-- 1:1 거래 규칙 (7단계, 12-11 사용자 확정)
--   거래 가능: 흡수 전 정수 · 장비(넘버스 포함, 착용 중은 빼고) · 희귀 보물 · 마석 · 장비 소재 · 균열석 · 골드
--   거래 불가: 소모품(물약·비약·스크롤·횃불·초기화권 등)
--   마을에서만 · Lv 10부터 · 1:1 은 수수료 없음(수수료는 거래소에만) · 올리는 칸 수 제한 없음
--   양쪽 「준비」 → 양쪽 「거래 확정」 → 서버가 한 번에 맞바꾸고 바로 저장 · 기록을 남긴다
local Materials = require(script.Parent.Materials)
local Treasures = require(script.Parent.Treasures)
local Items = require(script.Parent.Items)

local Trade = {}

Trade.MIN_LEVEL = 10
Trade.REQUEST_TIME = 30 -- 거래 요청 기다리는 초
Trade.RANGE = 24 -- 요청할 때 두 사람 거리(스터드)
Trade.MAX_LINES = 500 -- 한 사람이 올리는 줄 수: 사용자 「칸 수 제한 없게」 — 서버 보호용 안전선만
Trade.LOG_KEEP = 20 -- 내 데이터에 남기는 최근 거래 수
Trade.CONFIRM_DELAY = 1.5 -- 마지막에 물건이 바뀐 뒤 이 초 안에는 「거래 확정」을 못 누름(바꿔치기 막기)

-- d.items 의 id 가 거래 되는 것인가(장비 소재 · 희귀 보물 · 균열석 등 소재 아이템)
function Trade.itemTradable(itemId: string): boolean
	if Materials.fromItemId(itemId) then
		return true
	end
	if Treasures.list[itemId] then
		return true
	end
	local it = Items.list[itemId]
	return it ~= nil and it.material == true
end

return Trade
