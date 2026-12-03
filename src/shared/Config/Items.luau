-- 아이템 이름표 (가방·상점이 생기기 전까지 알림·대화 표시용). 희귀 보물 13종은 Config/Treasures
local Treasures = require(script.Parent.Treasures)
local Consumables = require(script.Parent.Consumables)

local Items = {}

Items.list = {
	hp_potion = { name = "하급 회복 물약" }, -- 소모품 정의는 Config/Consumables
	job_reset_ticket = { name = "직업 초기화권" }, -- 교관에게 직업 초기화(나중에 99R 상품으로 판매)
}

function Items.name(id: string): string
	local it = Consumables.list[id] or Items.list[id] or Treasures.list[id]
	return if it then it.name else id
end

return Items
