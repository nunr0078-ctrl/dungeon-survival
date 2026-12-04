-- 마을 NPC·교관 외형 (12-05 v2, 더 포지 방식): 각진 기본(블록) 몸 + 직접 그린 평면 옷(셔츠·바지)
-- + 직접 그린 얼굴(클래식 머리에 붙임) + 머리카락·수염·모자 같은 딱딱한 액세서리만.
-- shirt/pants/face = 업로드한 이미지 ID(tools/npc_clothes.py 로 그림), rigid = 카탈로그 에셋 ID.
local NpcLooks = {}

-- 키: TownNpcs id 또는 "Instructor_<직업>"
NpcLooks.list = {
	Merchant = { -- 잡화상 하르만
		skin = Color3.fromRGB(226, 190, 160),
		shirt = 100393731394063, pants = 87035906754394, face = 101038087986177,
		rigid = { { 117380653540082, "Hair" }, { 75064057337639, "Face" } },
	},
	Smith = { -- 대장장이 볼그림(드워프: 작고 넓게)
		skin = Color3.fromRGB(214, 168, 140), height = 0.85, width = 1.2,
		shirt = 133005081040550, pants = 104110041445640, face = 74494226007592,
		rigid = { { 110068260566739, "Face" } }, -- 뒤 앞치마 액세서리는 넓은 몸에서 검은 덩어리로 보여 뺌(앞치마는 셔츠 그림에 있음)
	},
	Priest = { -- 사제 아델린
		skin = Color3.fromRGB(240, 212, 190),
		shirt = 129008550435472, pants = 103435786129367, face = 74540352769581,
		rigid = { { 6536289312, "Hair" }, { 91243503723716, "Hat" } },
	},
	Broker = { -- 거래 중개인 페릭스 로웰
		skin = Color3.fromRGB(226, 190, 160),
		shirt = 131272290770377, pants = 83868240532321, face = 133775186482969,
		rigid = { { 107276869975623, "Hair" } },
	},
	BountyClerk = { -- 현상금 관리인 카일 블랙번
		skin = Color3.fromRGB(210, 170, 140),
		shirt = 83438664534110, pants = 94353726395969, face = 126639728426628,
		rigid = { { 79826817759489, "Hair" } },
	},
	Librarian = { -- 사서 오르벨(엘프)
		skin = Color3.fromRGB(236, 214, 196),
		shirt = 122616508108547, pants = 89030291233238, face = 78572587187192,
		rigid = { { 120199289727966, "Hair" }, { 13452778789, "Face" }, { 107180219010431, "Face" } },
	},
	HallKeeper = { -- 전당지기 늙은 가렛
		skin = Color3.fromRGB(214, 176, 150),
		shirt = 70590875792516, pants = 111002673370625, face = 105838826592953,
		rigid = { { 123593248559269, "Hair" }, { 103970674901498, "Face" }, { 74970669, "Face" } },
	},
	Instructor_Mage = { -- 마법사 교관 일레나(12-05 사용자: 할머니 말고 미녀)
		skin = Color3.fromRGB(244, 218, 200),
		shirt = 133791281738293, pants = 93635773302230, face = 115775263951606,
		rigid = { { 72544525374640, "Hair" }, { 139264520350116, "Hat" } },
	},
}

return NpcLooks
