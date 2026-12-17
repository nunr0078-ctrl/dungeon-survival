-- 영혼석 상점(8단계 과금, 12-11 사용자 확정) — 가격·혜택 표
--   게임패스(한 번 사면 영구): VIP 999R · 경험치 2배 375R · 정수 드롭률 2배 399R  (정수 프리셋은 12-11 사용자: 없앰)
--   개발자 상품(살 때마다): 영혼석 묶음 4단계 · 강화 확률 상승권 39R · 강화 보호권 49R · 정수 강화 확률 상승권 99R · 정수 강화 보호권 199R · 종족 변경권 35R · 직업 초기화권 99R
--   영혼석 = 다른 게임의 「다이아」 같은 재화(12-11 사용자): 강화·편의 상품은 영혼석으로도(1R = 영혼석 5개) · 골드 사기는 내 레벨 기준(12-17, Economy)
--   상품 번호는 12-11 Open Cloud 로 만든 것(크리에이터 허브 「던전에서 살아남기」 · 유니버스 10780262797)
--   그림(icon)은 지금 선 아이콘 — 그래픽 작업 때 트리포 그림으로(12-11 사용자)
local Shop = {}

Shop.STONE_PER_ROBUX = 5 -- 영혼석 묶음 기준(보너스 계산)·로벅스 상품을 영혼석으로 살 때 값
Shop.STONE_BUY_MAX = 99 -- 12-17 영혼석으로 한 번에 살 수 있는 개수(카드 안 [−][n][+])

Shop.VIP = {
	key = "VIP", kind = "pass", id = 2117983170, price = 999, name = "VIP",
	perks = { "이름 앞 VIP 표시", "금색 채팅 · 말풍선 금테", "거래소 수수료 7% → 3%", "상점 판매 골드 · 경험치 +20%" },
	SELL_GOLD = 1.2, -- 상점에 마석·보물 팔 때만(12-11 사용자)
	EXP = 1.2, -- 경험치 2배와 겹치면 곱해서 2.4배(12-11 사용자)
	MARKET_FEE = 0.03,
}

-- 탭
Shop.TABS = {
	{ id = "pick", name = "추천" },
	{ id = "pass", name = "게임패스" },
	{ id = "stone", name = "영혼석" },
	{ id = "util", name = "강화 · 편의" },
	{ id = "gold", name = "골드" },
	{ id = "style", name = "치장" },
}

-- kind: pass(게임패스) · product(개발자 상품, 로벅스 — stonePrice 가 있으면 영혼석으로도) · stone(영혼석으로만)
-- grant: 살 때 주는 것 — stones(영혼석) · gold · item = { 아이템 id, 개수 } · raceRerolls
Shop.list = {
	{ key = "Exp2x", kind = "pass", id = 2117257181, price = 375, name = "경험치 2배", desc = "영구 · 몬스터 경험치 2배", icon = "stats", tabs = { "pick", "pass" } },
	{ key = "EssenceDrop2x", kind = "pass", id = 2116819282, price = 399, name = "정수 드롭률 2배", desc = "영구 · 정수가 2배 잘 나옴", icon = "essence", tabs = { "pick", "pass" } },

	{ key = "Stone500", kind = "product", id = 3742643703, price = 100, name = "영혼석 500", stones = 500, gems = 1, tabs = { "stone" }, grant = { stones = 500 } },
	{ key = "Stone2200", kind = "product", id = 3742643806, price = 400, name = "영혼석 2,200", stones = 2200, gems = 2, tabs = { "pick", "stone" }, grant = { stones = 2200 } },
	{ key = "Stone6000", kind = "product", id = 3742643815, price = 1000, name = "영혼석 6,000", stones = 6000, gems = 3, tabs = { "pick", "stone" }, grant = { stones = 6000 } },
	{ key = "Stone16000", kind = "product", id = 3742643821, price = 2500, name = "영혼석 16,000", stones = 16000, gems = 4, best = true, tabs = { "pick", "stone" }, grant = { stones = 16000 } },

	-- 12-17 사용자 「하나씩 사는 게 시간 아깝다」: 로블록스 결제창은 한 번에 1개라 로벅스는 묶음 상품(5장 −10% · 10장 −15%, 5R 단위 내림),
	--   영혼석은 카드 안에서 개수를 골라 한 번에(묶음 카드는 개수 고르기 없음 — bundle = true). 상품 번호는 Open Cloud 로 만든 것
	{ key = "EnhanceUp", kind = "product", id = 3742643829, price = 39, stonePrice = 195, name = "강화 확률 상승권", desc = "다음 강화 성공 +10% · 1회", icon = "equip", tabs = { "pick", "util" }, grant = { item = { "enhance_up_ticket", 1 } } },
	{ key = "EnhanceUp5", kind = "product", id = 3747021051, price = 175, stonePrice = 875, bundle = true, name = "강화 확률 상승권 5장", desc = "1장씩보다 약 10% 저렴 · 5회", icon = "equip", tabs = { "util" }, grant = { item = { "enhance_up_ticket", 5 } } },
	{ key = "EnhanceUp10", kind = "product", id = 3747021147, price = 330, stonePrice = 1650, bundle = true, name = "강화 확률 상승권 10장", desc = "1장씩보다 약 15% 저렴 · 10회", icon = "equip", tabs = { "util" }, grant = { item = { "enhance_up_ticket", 10 } } },
	{ key = "EnhanceGuard", kind = "product", id = 3742643839, price = 49, stonePrice = 245, name = "강화 보호권", desc = "실패해도 파괴만 막음 · 1회", icon = "equip", tabs = { "pick", "util" }, grant = { item = { "enhance_guard_ticket", 1 } } },
	{ key = "EnhanceGuard5", kind = "product", id = 3747021152, price = 220, stonePrice = 1100, bundle = true, name = "강화 보호권 5장", desc = "1장씩보다 약 10% 저렴 · 5회", icon = "equip", tabs = { "util" }, grant = { item = { "enhance_guard_ticket", 5 } } },
	{ key = "EnhanceGuard10", kind = "product", id = 3747021156, price = 415, stonePrice = 2075, bundle = true, name = "강화 보호권 10장", desc = "1장씩보다 약 15% 저렴 · 10회", icon = "equip", tabs = { "util" }, grant = { item = { "enhance_guard_ticket", 10 } } },
	-- 정수 강화권(12-16 밤 사용자: 로벅스 또는 영혼석 · 상승권 99R · 보호권 199R, 상품 번호는 Open Cloud 로 만든 것)
	{ key = "EssEnhUp", kind = "product", id = 3746748130, price = 99, stonePrice = 495, name = "정수 강화 확률 상승권", desc = "신전 정수 강화 확률 ×1.5 · 1회", icon = "essence", tabs = { "pick", "util" }, grant = { item = { "ess_enh_up_ticket", 1 } } },
	{ key = "EssEnhUp5", kind = "product", id = 3747021165, price = 445, stonePrice = 2225, bundle = true, name = "정수 강화 확률 상승권 5장", desc = "1장씩보다 약 10% 저렴 · 5회", icon = "essence", tabs = { "util" }, grant = { item = { "ess_enh_up_ticket", 5 } } },
	{ key = "EssEnhUp10", kind = "product", id = 3747021168, price = 840, stonePrice = 4200, bundle = true, name = "정수 강화 확률 상승권 10장", desc = "1장씩보다 약 15% 저렴 · 10회", icon = "essence", tabs = { "util" }, grant = { item = { "ess_enh_up_ticket", 10 } } },
	{ key = "EssEnhGuard", kind = "product", id = 3746748318, price = 199, stonePrice = 995, name = "정수 강화 보호권", desc = "실패해도 정수가 부서지지 않음 · 1회", icon = "essence", tabs = { "pick", "util" }, grant = { item = { "ess_enh_guard_ticket", 1 } } },
	{ key = "EssEnhGuard5", kind = "product", id = 3746749611, price = 899, stonePrice = 4495, bundle = true, name = "정수 강화 보호권 5장", desc = "1장씩보다 약 10% 저렴 · 5회", icon = "essence", tabs = { "util" }, grant = { item = { "ess_enh_guard_ticket", 5 } } },
	{ key = "EssEnhGuard10", kind = "product", id = 3747021175, price = 1690, stonePrice = 8450, bundle = true, name = "정수 강화 보호권 10장", desc = "1장씩보다 약 15% 저렴 · 10회", icon = "essence", tabs = { "util" }, grant = { item = { "ess_enh_guard_ticket", 10 } } },
	{ key = "RaceTicket", kind = "product", id = 3742643847, price = 35, stonePrice = 175, name = "종족 변경권", desc = "종족 다시 뽑기 1회", icon = "race", tabs = { "pick", "util" }, grant = { raceRerolls = 1 } },
	{ key = "JobReset", kind = "product", id = 3742643857, price = 99, stonePrice = 495, name = "직업 초기화권", desc = "직업을 다시 고름 · 교관에게", icon = "skill", tabs = { "util" }, grant = { item = { "job_reset_ticket", 1 } } },

	-- 골드 사기(영혼석으로만) — 12-17 재화 기준(docs/ECONOMY.md, 사용자 「레벨 기준이 낫겠다」): 1시간 사냥 = 영혼석 1,250,
	--   주는 골드 = 「지금 내 레벨에서 그만큼 사냥한 골드」(Economy.goldPack) — 누가 사도 같은 시간 가치. 클수록 덤
	{ key = "Gold1", kind = "stone", stonePrice = 250, name = "골드 주머니", goldHours = 0.2, goldBonus = 0, coins = 1, tabs = { "gold" }, grant = { goldHours = 0.2 } },
	{ key = "Gold2", kind = "stone", stonePrice = 1250, name = "골드 자루", goldHours = 1, goldBonus = 0.1, coins = 2, tabs = { "gold" }, grant = { goldHours = 1, goldBonus = 0.1 } },
	{ key = "Gold3", kind = "stone", stonePrice = 5000, name = "골드 상자", goldHours = 4, goldBonus = 0.2, coins = 3, best = true, tabs = { "gold" }, grant = { goldHours = 4, goldBonus = 0.2 } },
}

-- 영혼석으로 살 때 개수를 고를 수 있는 상품(12-17): 쌓이는 것(아이템·종족 변경권·골드) 중 묶음이 아닌 것
function Shop.multi(item): boolean
	local g = item.grant or {}
	return item.stonePrice ~= nil and not item.bundle and (g.item ~= nil or g.raceRerolls ~= nil or g.gold ~= nil or g.goldHours ~= nil)
end

-- 묶음 보너스 %: 영혼석 묶음은 1R = 5개, 골드는 영혼석 100 = 20만 G 기준
function Shop.bonus(item): number
	if item.stones then
		return math.floor((item.stones / (item.price * Shop.STONE_PER_ROBUX) - 1) * 100 + 0.5)
	elseif item.goldHours then
		return math.floor((item.goldBonus or 0) * 100 + 0.5)
	end
	return 0
end

Shop.byKey = { VIP = Shop.VIP }
Shop.byId = {} -- 개발자 상품 번호 → 상품
Shop.passes = { Shop.VIP } -- 게임패스 전부
for _, it in Shop.list do
	Shop.byKey[it.key] = it
	if it.kind == "product" and it.id ~= 0 then
		Shop.byId[it.id] = it
	elseif it.kind == "pass" then
		table.insert(Shop.passes, it)
	end
end

return Shop
