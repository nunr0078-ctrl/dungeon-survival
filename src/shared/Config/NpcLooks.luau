-- 마을 NPC·교관 외형 (12-05 v2, 더 포지 방식): 각진 기본(블록) 몸 + 직접 그린 평면 옷(셔츠·바지)
-- + 얼굴(클래식 머리에 붙임) + 머리카락·수염·모자 같은 딱딱한 액세서리만.
-- shirt/pants = 업로드한 이미지 ID(tools/npc_clothes.py 로 그림), rigid = 카탈로그 에셋 ID.
-- hairOffset = 앞머리가 얼굴 그림을 가릴 때 머리 액세서리를 살짝 위·뒤로(용접 C0 기준).
-- face = 얼굴 이미지 ID(12-05 v3): 직접 그린 얼굴은 별로라 교체 — 아저씨들은 더 포지처럼 로블록스 클래식 얼굴,
--        여자·젊은 남자는 인기작(Fashion Frenzy 등)이 쓰는 무료 애니풍 얼굴 데칼.
local NpcLooks = {}

-- 키: TownNpcs id 또는 "Instructor_<직업>"
NpcLooks.list = {
	Merchant = { -- 잡화상 하르만
		skin = Color3.fromRGB(226, 190, 160),
		shirt = 100393731394063, pants = 87035906754394, face = 616395480,
		rigid = { { 117380653540082, "Hair" }, { 75064057337639, "Face" } },
	},
	Smith = { -- 대장장이 볼그림(드워프: 작고 넓게)
		skin = Color3.fromRGB(214, 168, 140), height = 0.85, width = 1.2,
		shirt = 133005081040550, pants = 104110041445640, face = 31117192,
		rigid = { { 110068260566739, "Face" } }, -- 뒤 앞치마 액세서리는 넓은 몸에서 검은 덩어리로 보여 뺌(앞치마는 셔츠 그림에 있음)
	},
	Priest = { -- 사제 아델린
		skin = Color3.fromRGB(240, 212, 190),
		shirt = 129008550435472, pants = 103435786129367, face = 3514936545,
		clothTint = Color3.fromRGB(160, 158, 154), -- 12-23 흰 사제복이 촛불에 하얗게 타 버려서 눌러 둠
		rigid = { { 108194721964033, "Hair" }, { 91243503723716, "Hat" } }, -- 12-05 v4 사용자 선택: 금발 웨이브
	},
	Broker = { -- 거래 중개인 페릭스 로웰
		skin = Color3.fromRGB(226, 190, 160),
		shirt = 131272290770377, pants = 83868240532321, face = 10008676831,
		rigid = { { 15677811719, "Hair" } }, -- 12-05 v4 사용자 선택: 긴 갈색 낮은 묶음머리
	},
	BountyClerk = { -- 현상금 관리인 카일 블랙번
		skin = Color3.fromRGB(210, 170, 140),
		shirt = 83438664534110, pants = 94353726395969, face = 135386952578192,
		rigid = { { 130455305856045, "Hair" } }, -- 12-05 「화려하게」: 붉은 긴 스파이키 머리
	},
	Librarian = { -- 사서 오르벨(엘프)
		skin = Color3.fromRGB(236, 214, 196),
		shirt = 122616508108547, pants = 89030291233238, face = 11577186054,
		rigid = { { 73887995698715, "Hair" }, { 13452778789, "Face" }, { 107180219010431, "Face" } }, -- 12-05 v4 사용자 선택: 짧은 은발
	},
	HallKeeper = { -- 전당지기 늙은 가렛
		skin = Color3.fromRGB(214, 176, 150),
		shirt = 70590875792516, pants = 111002673370625, face = 8560915,
		rigid = { { 123593248559269, "Hair" }, { 103970674901498, "Face" }, { 74970669, "Face" } },
	},
	Instructor_Mage = { -- 마법사 교관 일레나(12-05 사용자: 할머니 말고 미녀)
		skin = Color3.fromRGB(244, 218, 200),
		shirt = 133791281738293, pants = 93635773302230, face = 4213810060,
		rigid = { { 135055887551303, "Hair" }, { 139264520350116, "Hat" } }, -- 12-05 v4 사용자 선택: 진보라 긴 머리
	},
	Instructor_Warrior = { -- 전사 교관 브론 하겐(12-05 사용자 선택: 회색 머리·수염 노병 + 흉터 무뚝뚝 얼굴)
		skin = Color3.fromRGB(214, 170, 140),
		shirt = 92054120893935, pants = 77907813361972, face = 255828374,
		rigid = { { 74170858161510, "Hair" } },
	},
	Instructor_Archer = { -- 궁수 교관 카엘 토렌(초록 머리 + 미소 얼굴, 앞머리가 눈을 가려 머리를 살짝 뒤로)
		skin = Color3.fromRGB(222, 184, 150),
		shirt = 138943132729924, pants = 93287648236050, face = 1868539477,
		rigid = { { 102018494553093, "Hair" } }, hairOffset = Vector3.new(0, -0.2, -0.25),
	},
	Instructor_Rogue = { -- 도적 교관 쉐이(여): 「안대 같은 걸로 눈 가려버리자」 + 「보라는 일레나와 겹쳐 검게」 → 검정 옷·검은 묶음머리·검은 눈가리개
		skin = Color3.fromRGB(238, 210, 190),
		shirt = 93385120050715, pants = 118674257800543, face = 3994345447,
		rigid = { { 87085089945968, "Hair" }, { 14194512385, "Face" } }, hairOffset = Vector3.new(0, -0.2, -0.25),
	},
	-- 12-10 밤 다듬기: 얼굴을 다른 NPC 계열로 다시 고름 — 남자 = 하르만·볼그림·브론과 같은 로블록스 공식 클래식 얼굴(세드릭 차분·칼라크 성난 눈썹·그림하르 반쯤 감은 미소), 여자 = 패션 프렌지식 애니 눈(일레나와 같은 제작자 세트). 이리스는 앞머리가 눈을 덮어 머리를 살짝 위·뒤로
	-- 12-10 종족 강화 NPC: 얼굴·머리는 다른 NPC처럼(아저씨 = 클래식 얼굴, 여자·젊은 남자 = 애니풍 얼굴 데칼 + 카탈로그 머리카락).
	-- 그린 옷(tools/npc_clothes.py Race*, 12-10 밤 다듬어 업로드 — 문서\DungeonAssets\npc_clothes)
	RaceHuman = { -- 오러 검사 세드릭 베인: 단정한 짧은 흑갈색 머리 + 차분하고 날카로운 눈
		skin = Color3.fromRGB(222, 186, 156), torso = Color3.fromRGB(40, 50, 92), arm = Color3.fromRGB(128, 132, 140), leg = Color3.fromRGB(52, 52, 58), height = 1.05,
		shirt = 107988835189735, pants = 121253171028799, face = 13038247, rigid = { { 93466934451365, "Hair" } }, hairLift = Vector3.new(0, -0.1, 0.06), -- 12-11 앞머리 한 가닥이 늘 눈을 가리던 머리 → 뒤로 넘긴 짧은 흑갈색 머리(살짝 내려 뒷목 덮음)
	},
	RaceBarbarian = { -- 혼령 각인사 칼라크: 거친 긴 머리 + 덥수룩한 수염 + 매서운 눈
		skin = Color3.fromRGB(190, 140, 108), torso = Color3.fromRGB(92, 66, 44), leg = Color3.fromRGB(84, 62, 44), height = 1.12, width = 1.2,
		shirt = 73253138213724, pants = 107498707281679, face = 7131857, rigid = { { 82359650058463, "Hair" }, { 109119040723006, "Face" } }, hairLift = Vector3.new(0, 0.15, 0.1), -- 12-11 얼굴 크기를 바로잡은 뒤엔 살짝 들어도 뒷머리가 덮임
	},
	RaceBeastkin = { -- 영혼수 조련사 이리스: 주황 여우 귀 머리 + 여우 꼬리 + 나른한 호박색 눈
		skin = Color3.fromRGB(232, 196, 160), torso = Color3.fromRGB(156, 104, 54), arm = Color3.fromRGB(156, 104, 54), leg = Color3.fromRGB(86, 62, 44),
		shirt = 82442184932185, pants = 100302476454766, face = 492754875, rigid = { { 70902756619727, "Hair" }, { 103028110934408, "Waist" } }, hairLift = Vector3.new(0, 0.35, 0.16), -- 12-10 앞머리가 눈을 덮던 머리 → 여우 귀 달린 주황 머리(귀여운 여우 오렌지 머리)
	},
	RaceFairy = { -- 정령술사 엘루네아: 긴 은발 + 엘프 귀(사서 오르벨과 같은 귀) + 맑은 푸른 눈
		skin = Color3.fromRGB(244, 226, 214), torso = Color3.fromRGB(150, 188, 214), arm = Color3.fromRGB(150, 188, 214), leg = Color3.fromRGB(140, 178, 206),
		shirt = 86604468069312, pants = 79153227026981, face = 492753598, rigid = { { 91893744508181, "Hair" }, { 13452778789, "Face" } }, hairLift = Vector3.new(0, 0.3, 0.12), -- 12-10 눈을 덮던 머리 → 긴 흰 엘프 머리
	},
	RaceDwarf = { -- 룬 장인 그림하르: 대머리 + 길고 흰 수염 + 클래식 얼굴
		skin = Color3.fromRGB(214, 170, 140), torso = Color3.fromRGB(62, 70, 88), leg = Color3.fromRGB(50, 46, 44), height = 0.82, width = 1.25,
		shirt = 106717198579105, pants = 130587159721714, face = 7074749, rigid = { { 118404329146629, "Face" } },
	},
}

return NpcLooks
