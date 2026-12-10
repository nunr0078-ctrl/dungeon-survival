-- 영혼석 상점(8단계 과금, 12-11 사용자 확정) — 가격·혜택 표. 상품 번호(id)는 크리에이터 허브에서 만든 뒤 채운다(0 = 아직 없음).
--   게임패스(한 번 사면 영구): VIP 999R · 경험치 2배 375R · 정수 드롭률 2배 399R
--   개발자 상품(살 때마다): 영혼석 묶음 4단계 · 강화 확률 상승권 39R · 강화 보호권 49R · 종족 변경권 35R · 직업 초기화권 99R · 정수 프리셋 199R
--   그림(icon)은 지금 선 아이콘 — 그래픽 작업 때 트리포 그림으로(12-11 사용자)
local Shop = {}

Shop.VIP = {
	key = "VIP", kind = "pass", id = 0, price = 999, name = "VIP",
	perks = { "이름 앞 VIP 표시", "금색 채팅 · 말풍선 금테", "거래소 수수료 7% → 3%", "골드 · 경험치 +20%" },
	GOLD_EXP = 0.2, MARKET_FEE = 0.03,
}

-- 탭
Shop.TABS = {
	{ id = "pick", name = "추천" },
	{ id = "pass", name = "게임패스" },
	{ id = "stone", name = "영혼석" },
	{ id = "util", name = "강화 · 편의" },
	{ id = "style", name = "치장" },
}

-- 영혼석 묶음: 기준 1R = 영혼석 5개, 클수록 더 줌
Shop.BASE_RATE = 5

Shop.list = {
	{ key = "Exp2x", kind = "pass", id = 0, price = 375, name = "경험치 2배", desc = "영구 · 몬스터 경험치 2배", icon = "stats", tabs = { "pick", "pass" } },
	{ key = "EssenceDrop2x", kind = "pass", id = 0, price = 399, name = "정수 드롭률 2배", desc = "영구 · 정수가 2배 잘 나옴", icon = "essence", tabs = { "pick", "pass" } },

	{ key = "Stone500", kind = "product", id = 0, price = 100, name = "영혼석 500", stones = 500, gems = 1, tabs = { "stone" } },
	{ key = "Stone2200", kind = "product", id = 0, price = 400, name = "영혼석 2,200", stones = 2200, gems = 2, tabs = { "pick", "stone" } },
	{ key = "Stone6000", kind = "product", id = 0, price = 1000, name = "영혼석 6,000", stones = 6000, gems = 3, tabs = { "pick", "stone" } },
	{ key = "Stone16000", kind = "product", id = 0, price = 2500, name = "영혼석 16,000", stones = 16000, gems = 4, best = true, tabs = { "pick", "stone" } },

	{ key = "EnhanceUp", kind = "product", id = 0, price = 39, name = "강화 확률 상승권", desc = "다음 강화 확률 +10% · 1회", icon = "equip", tabs = { "pick", "util" } },
	{ key = "EnhanceGuard", kind = "product", id = 0, price = 49, name = "강화 보호권", desc = "파괴만 막음 · 1회", icon = "equip", tabs = { "pick", "util" } },
	{ key = "RaceTicket", kind = "product", id = 0, price = 35, name = "종족 변경권", desc = "종족 다시 뽑기 1회", icon = "race", tabs = { "pick", "util" } },
	{ key = "JobReset", kind = "product", id = 0, price = 99, name = "직업 초기화권", desc = "직업을 다시 고름", icon = "skill", tabs = { "util" } },
	{ key = "EssencePreset", kind = "pass", id = 0, price = 199, name = "정수 프리셋", desc = "정수 3개 조합 2세트 저장", icon = "essence", tabs = { "util" } },
}

-- 묶음 보너스 %(기준 1R = 5개 대비)
function Shop.bonus(item): number
	if not item.stones then
		return 0
	end
	return math.floor((item.stones / (item.price * Shop.BASE_RATE) - 1) * 100 + 0.5)
end

Shop.byKey = { VIP = Shop.VIP }
for _, it in Shop.list do
	Shop.byKey[it.key] = it
end

return Shop
