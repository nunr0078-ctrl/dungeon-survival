-- 마을 건물 앞 NPC (12-04, 임시 블록 몸). 건물 앞 큰길 가장자리에 서서 길 쪽을 본다.
-- 원작에서 각 가게 주인 이름을 못 찾아 직책 이름만 쓴다. 기능이 있는 곳(상점·대장간·신전)은
-- 그 건물의 기존 말 걸기(Body의 프롬프트)를 NPC 자리로 옮긴 것이고, 나머지는 「준비 중」 대사만 한다.
local TownNpcs = {}

TownNpcs.EDGE_X = 13 -- 큰길(폭 30) 한가운데에서 떨어진 거리

TownNpcs.list = {
	{ building = "상점", id = "Merchant", title = "상점", name = "상인", torso = Color3.fromRGB(176, 128, 58), uses = "Body" },
	{ building = "대장간", id = "Smith", title = "대장간", name = "대장장이", torso = Color3.fromRGB(92, 70, 58), uses = "Body" },
	{ building = "신전", id = "Priest", title = "신전", name = "사제", torso = Color3.fromRGB(226, 220, 200), uses = "Body" },
	{
		building = "거래소", id = "Broker", title = "거래소", name = "거래 중개인", torso = Color3.fromRGB(70, 96, 150),
		lines = { "물건을 사고팔 사람을 이어 주는 곳이지. 아직 장부를 정리하는 중이니 나중에 오게." },
	},
	{
		building = "현상수배소", id = "BountyClerk", title = "현상수배소", name = "현상금 관리인", torso = Color3.fromRGB(128, 44, 40),
		lines = { "게시판에 붙은 놈들 얼굴 잘 봐 둬. 현상금 의뢰는 곧 받기 시작한다." },
	},
	{
		building = "도서관", id = "Librarian", title = "도서관", name = "사서", torso = Color3.fromRGB(60, 92, 70),
		lines = { "던전에서 본 것들은 언젠가 여기 기록으로 남게 될 겁니다. 아직 책장을 채우는 중이에요." },
	},
	{
		building = "명예의 전당", id = "HallKeeper", title = "명예의 전당", name = "전당 관리인", torso = Color3.fromRGB(196, 160, 72),
		lines = { "이곳엔 이름을 남긴 탐험가들이 걸린다. 너도 언젠가 저 벽에 걸릴지 모르지." },
	},
}

return TownNpcs
