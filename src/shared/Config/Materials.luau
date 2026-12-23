-- 장비 소재 (12-04 확정): 몬스터에게서 그 몬스터의 소재가 가끔 나오고, 모아서 대장간에서 장비를 만든다
--   단계 = 장비 소재 단계(1~6). 만든 소재 이름이 장비 이름이 된다(와이번 가죽 갑옷·샤벨타이거 가죽 갑옷 — 같은 2단계)
--   kind: metal(무기·중갑·방패·반지) / leather(경갑) / wood(활·지팡이)
--   이번 판에 주운 소재는 「이번 판 파밍물」이다(쓰러지면 떨굼). 가방 아이템 id 는 "mat_" + id
--   이름 뒤 *: 원작에 단계가 안 나와서 붙인 것
local Materials = {}

Materials.list = {
	-- 1단계
	Steel = { name = "강철", tier = 1, kind = "metal", from = { "Kobold", "KoboldShield", "GoblinSword", "SkeletonWarrior", "Gnome" } },
	BladeWolfHide = { name = "칼날늑대 가죽", tier = 1, kind = "leather", from = { "BladeWolf", "GiantBladeWolf", "BloodBladeWolf", "HalfMoonRockBear" } }, -- *
	Ash = { name = "물푸레나무", tier = 1, kind = "wood", from = { "Goblin", "Dryad", "GoblinArcher", "SkeletonArcher" } }, -- *
	-- 2단계
	Laitinum = { name = "라이티늄", tier = 2, kind = "metal", from = { "StoneGolem", "MegalithSoldier", "SteelGuard", "IronFalcon" } },
	WyvernHide = { name = "와이번 가죽", tier = 2, kind = "leather", from = { "Wyvern", "WyvernLord" } },
	SaberHide = { name = "샤벨타이거 가죽", tier = 2, kind = "leather", from = { "SaberTiger", "Werewolf", "ChimeraWolf" } }, -- *
	Redwood = { name = "레드우드", tier = 2, kind = "wood", from = { "Redwood", "OrcArcher" } },
	-- 3단계
	Idium = { name = "아이디움", tier = 3, kind = "metal", from = { "BlueGiant", "OrcGreatWarrior", "Dullahan", "StoneBurn" } },
	TrollHide = { name = "트롤 가죽", tier = 3, kind = "leather", from = { "Troll", "HalfTroll" } }, -- *
	TrollBone = { name = "트롤 뼈", tier = 3, kind = "wood", from = { "Troll", "HalfTroll", "BoneDragonian" } },
	-- 4단계
	Moonstone = { name = "월광석", tier = 4, kind = "metal", from = { "SeabedGuard", "IronWing", "BrassExecutioner", "ArcaneGolem" } },
	GigaWolfHide = { name = "기가울프 가죽", tier = 4, kind = "leather", from = { "GigaWolf", "HellHound" } }, -- * (게임에 바실리스크가 없어 바꿈)
	Bortal = { name = "보르탈 나무", tier = 4, kind = "wood", from = { "CharmFlower", "TaintedSnowSpirit" } },
	-- 5단계
	Mithril = { name = "미스릴", tier = 5, kind = "metal", from = { "FrostKnight", "WraithKnight", "GuardianAngel" } },
	Adamantium = { name = "아다만티움", tier = 5, kind = "metal", from = { "LavaGiant", "HellKnight", "GlacierGiant" } },
	OgreHide = { name = "오우거 가죽", tier = 5, kind = "leather", from = { "Ogre" } },
	MithrilRod = { name = "미스릴 심", gear = "미스릴", tier = 5, kind = "wood", from = { "FrostKnight", "WraithKnight", "GuardianAngel" } }, -- 지팡이·활에 넣는 미스릴 심(장비 이름은 「미스릴 지팡이」)
	-- 6단계(1·2등급에게서 아주 드물게)
	Mystium = { name = "미스티움", tier = 6, kind = "metal", from = {}, rareFromGrade = 2 },
	DrakeHide = { name = "드레이크 가죽", tier = 6, kind = "leather", from = { "Drake", "RedDragon" } }, -- *
	WorldTree = { name = "세계수", tier = 6, kind = "wood", from = { "PrimalEarth", "PrimalWater", "PrimalFire", "PrimalWind" } }, -- *
}

-- 드롭 확률(몬스터 한 마리, 소재 하나당)
-- 12-23 사용자 「소재가 더럽게 안 나온다」: 8% → 20%(일반은 보상 ×2 라 실제 40%), 정예 60%. 때린 사람 모두 각자
Materials.DROP = { normal = 0.2, elite = 0.6, guardian = 0.8, boss = 1.0 }
Materials.BOSS_COUNT = { 2, 4 } -- 보스는 2~4개
Materials.TIER6_CHANCE = 0.15 -- 6단계 소재는 위 확률에 이 값을 한 번 더 곱한다(아주 드물게)
Materials.MYSTIUM_CHANCE = 0.03 -- 1·2등급 보스가 미스티움을 떨굴 확률

-- 제작: 소재 개수(부위별), 마석 = 그 단계 강화 1회 기본 비용 × CRAFT_STONE_MULT
Materials.CRAFT_COUNT = { weapon = 5, helm = 4, armor = 4, gloves = 4, legs = 4, boots = 4, shield = 6, ring = 2 }
Materials.CRAFT_STONE_MULT = 3

-- 몬스터 id → 떨구는 소재 id 목록
Materials.byMonster = {}
for id, m in Materials.list do
	m.id = id
	for _, mon in m.from do
		Materials.byMonster[mon] = Materials.byMonster[mon] or {}
		table.insert(Materials.byMonster[mon], id)
	end
end

-- 12-16 밤 상점 판매가(개당 골드, 사용자 「소재는 상점에 팔 수 있게」): 그 단계 장비에 쓰는 마석 등급 값의 2배(사용자 확정 — 마석보다 드물게 나오니까)
-- 12-23 드롭률을 올린 만큼 값을 내림(한 마리당 기대 골드는 예전과 거의 같다)
Materials.PRICE = { [1] = 400, [2] = 1200, [3] = 2400, [4] = 4000, [5] = 10000, [6] = 26000 }

function Materials.price(id: string): number
	local m = Materials.list[id]
	return if m then Materials.PRICE[m.tier] or 0 else 0
end

function Materials.itemId(id: string): string
	return "mat_" .. id
end

function Materials.fromItemId(itemId: string): string?
	local id = string.match(itemId, "^mat_(.+)$")
	return if id and Materials.list[id] then id else nil
end

-- 어떤 부위를 어떤 소재로 만들 수 있나: 무기는 종류에 맞는 재질(장검·철퇴·창·단검 = 금속, 장궁·지팡이 = 나무),
-- 방패·반지 = 금속, 방어구 = 금속(중갑) 또는 가죽(경갑)
function Materials.canCraft(matId: string, slot: string, weaponKind: string?, weaponMat: string?): boolean
	local m = Materials.list[matId]
	if not m then
		return false
	end
	if slot == "weapon" then
		return m.kind == (weaponMat or "metal")
	elseif slot == "shield" or slot == "ring" then
		return m.kind == "metal"
	end
	return m.kind == "metal" or m.kind == "leather"
end

return Materials
