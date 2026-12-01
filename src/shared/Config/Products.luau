-- 개발자 상품(로벅스 결제). id는 크리에이터 대시보드에서 상품을 만든 뒤 채운다. 0 = 아직 없음(구매 버튼 비활성).
local Products = {}

Products.list = {
	RaceTicket = {
		id = 0,
		name = "종족 변경권",
		desc = "종족 다시 뽑기 1회",
		grant = { raceRerolls = 1 },
	},
}

-- 상품 id → 상품 정보
Products.byId = {}
for key, product in Products.list do
	product.key = key
	if product.id ~= 0 then
		Products.byId[product.id] = product
	end
end

return Products
