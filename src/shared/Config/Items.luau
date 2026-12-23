-- 아이템 이름표 (가방·상점이 생기기 전까지 알림·대화 표시용). 희귀 보물 13종은 Config/Treasures
local Treasures = require(script.Parent.Treasures)
local Consumables = require(script.Parent.Consumables)

local Items = {}

Items.list = {
	-- 오늘의 상자(12-23 사용자 「가방에서 열기 누르면 … 마을에서만」): 오늘의 목표 셋을 다 끝내면 가방에 하나. 쌓이고, 거래는 안 됨. 여는 건 DailyService, 확률은 Config/DailyBox
	daily_box = { name = "오늘의 상자", desc = "오늘의 목표를 다 끝내면 받는 상자. 마을에서만 열 수 있다." },
	hp_potion = { name = "하급 회복 물약" }, -- 소모품 정의는 Config/Consumables
	job_reset_ticket = { name = "직업 초기화권" }, -- 교관에게 직업 초기화(나중에 99R 상품으로 판매)
	essence_remove_ticket = { name = "정수 지우기권" }, -- 신전에서 정수 하나 지우기(등급 상관없이 1장, 12-05). 코드로 뿌리고 나중에 영혼석 상점에서 판다
	enhance_up_ticket = { name = "강화 확률 상승권" }, -- 8단계 과금(12-11): 대장간 강화 때 켜면 성공 +10% · 1장
	ess_enh_up_ticket = { name = "정수 강화 확률 상승권" }, -- 12-16: 신전 정수 강화 때 켜면 그 단계 확률 × 1.5 · 1장
	ess_enh_guard_ticket = { name = "정수 강화 보호권" }, -- 12-16: 신전 정수 강화 때 켜면 실패해도 정수가 부서지지 않음 · 1장
	enhance_guard_ticket = { name = "강화 보호권" }, -- 8단계 과금(12-11): 대장간 강화 때 켜면 파괴 대신 −1 · 1장
	-- 균열석(12-10): 균열 수호자가 떨군다. 가방 「소재」 칸에 보이고, 종족 강화 6단계에 쓴다(쓰러져도 떨구지 않음)
	RiftStone = { name = "균열석", material = true, color = Color3.fromRGB(190, 110, 255), desc = "균열 수호자를 쓰러뜨리면 얻는 돌. 던전의 틈이 굳은 것이라고 한다. 종족 강화 6단계에 쓴다." },
}

function Items.name(id: string): string
	local it = Consumables.list[id] or Items.list[id] or Treasures.list[id]
	return if it then it.name else id
end

return Items
