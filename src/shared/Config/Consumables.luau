-- 소모품 1차 13종(12-04 컨펌): 회복 물약 4 · 비약 4 · 스크롤 4 · 횃불 → 12-19 라이트닝 스크롤 뺌(12종, 스크롤 3 = 보조만)
--   얻는 곳: 광장 상점(잡화상 하르만, 12-10 상점 창에서 사기) · 시작 퀘스트 보상(하급 물약)
--   쓰는 법: 가방 소모품 탭 「사용」, 또는 스킬 바 옆 빠른 칸 2개(R·T, 폰은 칸 터치)
--   원작: 포션은 먹거나 상처에 바르고, 바르면 아파서 전투 중엔 잘 안 씀 · 등급이 높을수록 잘 낫고 비쌈
--         스크롤은 찢어서 사용 · 근력 강화의 비약 = 일시적으로 근력 +10 · 횃불은 한 번 켜면 오래 감(투구 홈에 꽂음)
local Consumables = {}

-- kind: potion(회복+고통) · elixir(스탯 일시 상승) · scroll(일시 효과·마법) · torch(이번 판 내내 빛)
-- color: 아이콘 임시 그림 바탕색 · price: 6단계 상점 가격(골드, 설계)
Consumables.list = {
	-- 회복 물약: 2초에 걸쳐 최대 체력의 heal 만큼. 그동안 고통(이동 −50%, 공격·스킬 불가) — 잃은 체력이 많을수록 길다
	-- 12-17 재화 기준(docs/ECONOMY.md): 물약은 한 시간에 15개쯤 쓰면 그 구간 시간당 수입의 10~15% — 하급(초반) 1천 · 중급 3천 · 상급 1만 · 최상급 2만
	hp_potion = { name = "하급 회복 물약", kind = "potion", heal = 0.2, color = Color3.fromRGB(196, 70, 70), price = 1000, desc = "최대 체력의 20%를 2초에 걸쳐 회복. 바르는 동안 아파서 느려지고 공격할 수 없다" },
	hp_potion2 = { name = "중급 회복 물약", kind = "potion", heal = 0.35, color = Color3.fromRGB(206, 64, 64), price = 3000, desc = "최대 체력의 35%를 2초에 걸쳐 회복. 바르는 동안 아파서 느려지고 공격할 수 없다" },
	hp_potion3 = { name = "상급 회복 물약", kind = "potion", heal = 0.55, color = Color3.fromRGB(220, 56, 60), price = 10000, desc = "최대 체력의 55%를 2초에 걸쳐 회복. 바르는 동안 아파서 느려지고 공격할 수 없다" },
	hp_potion4 = { name = "최상급 회복 물약", kind = "potion", heal = 0.9, color = Color3.fromRGB(236, 74, 92), price = 20000, desc = "최대 체력의 90%를 2초에 걸쳐 회복. 바르는 동안 아파서 느려지고 공격할 수 없다" },
	-- 비약: stat +10, 3분
	elixir_str = { name = "근력 강화의 비약", kind = "elixir", stat = "str", value = 10, dur = 180, color = Color3.fromRGB(196, 120, 70), price = 3000, desc = "3분 동안 근력 +10" },
	elixir_agi = { name = "민첩 강화의 비약", kind = "elixir", stat = "agi", value = 10, dur = 180, color = Color3.fromRGB(110, 190, 120), price = 3000, desc = "3분 동안 민첩성 +10" },
	elixir_end = { name = "지구력 강화의 비약", kind = "elixir", stat = "endurance", value = 10, dur = 180, color = Color3.fromRGB(206, 176, 84), price = 3000, desc = "3분 동안 지구력 +10" },
	elixir_mind = { name = "정신력 강화의 비약", kind = "elixir", stat = "mental", value = 10, dur = 180, color = Color3.fromRGB(130, 120, 206), price = 3000, desc = "3분 동안 정신력 +10" },
	-- 스크롤(찢어서 사용)
	scroll_guard = { name = "물리 방어 보조 스크롤", kind = "scroll", stat = "physRes", value = 10, dur = 120, color = Color3.fromRGB(150, 150, 160), price = 2500, desc = "2분 동안 물리 내성 +10" },
	scroll_endure = { name = "상급 지구력 보조 스크롤", kind = "scroll", effect = "staminaCost", value = 0.7, dur = 120, color = Color3.fromRGB(196, 170, 90), price = 2500, desc = "2분 동안 기력 소모 −30%" },
	scroll_regen = { name = "기력 재생 보조 스크롤", kind = "scroll", effect = "staminaRegen", value = 2, dur = 60, color = Color3.fromRGB(220, 196, 96), price = 2500, desc = "1분 동안 기력 재생 2배" },
	scroll_lightning = { retired = true, name = "라이트닝 스크롤", kind = "scroll", effect = "lightning", value = 2.5, range = 30, color = Color3.fromRGB(226, 210, 96), price = 4000, desc = "바라보는 쪽 가장 가까운 적에게 번개(공격력 250%, 번개 속성)" },
	-- 횃불
	torch = { name = "횃불", kind = "torch", color = Color3.fromRGB(232, 150, 70), price = 1000, desc = "이번 판 내내 내 주변을 밝힌다(던전 안에서만)" },
}

-- 상점에 늘어놓는 순서(12-10 상점 사기): 물약 → 비약 → 스크롤 → 횃불
Consumables.ORDER = {
	"hp_potion", "hp_potion2", "hp_potion3", "hp_potion4",
	"elixir_str", "elixir_agi", "elixir_end", "elixir_mind",
	"scroll_guard", "scroll_endure", "scroll_regen", -- 12-19 사용자: 라이트닝 스크롤(공격 마법 스크롤)은 자리가 애매해 뺌 — 상점에서 안 팖(정의는 예전 저장 표시용으로만 남김)
	"torch",
}
Consumables.KIND_NAMES = { potion = "회복 물약", elixir = "비약", scroll = "스크롤", torch = "탐험 용품" }
Consumables.BUY_MAX = 99 -- 한 번에 살 수 있는 개수

Consumables.POTION_TIME = 2 -- 회복이 차오르는 시간
Consumables.PAIN_BASE = 1 -- 고통 기본 시간(초)
Consumables.PAIN_PER_MISSING = 2 -- 잃은 체력 비율 × 이 값만큼 더(최대 3초)
Consumables.PAIN_MAX = 3
Consumables.PAIN_SLOW = 0.5 -- 고통 동안 이동 속도 배수
Consumables.POTION_CD = 8 -- 물약끼리 공유 대기 시간
Consumables.QUICK_SLOTS = 2

for id, c in Consumables.list do
	c.id = id
end

function Consumables.get(id: string)
	return Consumables.list[id]
end

return Consumables
