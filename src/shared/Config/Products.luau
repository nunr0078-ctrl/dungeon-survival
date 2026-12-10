-- 개발자 상품(로벅스 결제). 12-11: 상품 전체 표는 Config/Shop(영혼석 상점) — 여기는 종족 창 「변경권 구매」 버튼용으로만 남김.
local Products = {}

Products.list = {
	RaceTicket = {
		id = 3742643847, -- Config/Shop RaceTicket 과 같은 상품(12-11 Open Cloud 로 만듦)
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
