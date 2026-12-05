-- 마을 건물 앞 NPC (12-04, 임시 블록 몸). 건물 앞 큰길 가장자리에 서서 길 쪽을 본다.
-- 원작에서 가게 주인 이름을 찾지 못해 이름·말투는 창작(12-04 사용자 지시). 말을 걸면 교관처럼 대화창이 뜬다.
--   action: 그 건물 기능(상점 팔기·대장간·신전 정수 지우기)을 여는 선택지. 없는 곳은 아직 「준비 중」.
local TownNpcs = {}

TownNpcs.EDGE_X = 13 -- 큰길(폭 30) 한가운데에서 떨어진 거리
TownNpcs.NAME_COLOR = Color3.fromRGB(240, 214, 150)

TownNpcs.list = {
	{
		building = "상점", id = "Merchant", title = "잡화상", name = "하르만", torso = Color3.fromRGB(176, 128, 58), uses = "Body",
		action = "물건을 판다",
		greet = "어서 오게. 던전에서 주워 온 게 있으면 보여 줘 봐. 값은 후하게 쳐 주지.",
		info = "마석이든 희귀 보물이든 내가 사 준다. 돈이 급하면 여기부터 들르게.",
	},
	{
		building = "대장간", id = "Smith", title = "대장장이", name = "볼그림", torso = Color3.fromRGB(92, 70, 58), uses = "Body",
		action = "제작 · 강화",
		greet = "흠, 무기 꼴을 보니 꽤 굴렀군. 소재 가져왔으면 내려놔.",
		info = "소재로 장비를 만들고, 장비 단계에 맞는 등급의 마석으로 강화하고, 좋은 장비의 힘을 다른 장비로 옮겨 주지.",
	},
	{
		building = "신전", id = "Priest", title = "사제", name = "아델린", torso = Color3.fromRGB(226, 220, 200), uses = "Body",
		action = "정수를 지운다",
		greet = "빛이 그대를 지켜 주기를. 몸에 깃든 정수가 무겁게 느껴지나요?",
		info = "흡수한 정수가 마음에 들지 않으면 정수 지우기권이나 영혼석, 아니면 큰돈을 바쳐 지울 수 있어요. 다만 한 번 지운 정수는 돌아오지 않아요.",
	},
	{
		building = "거래소", id = "Broker", title = "거래 중개인", name = "페릭스 로웰", torso = Color3.fromRGB(70, 96, 150),
		greet = "거래소에 온 걸 환영하네. 아쉽게도 장부 정리가 아직 안 끝났어.",
		info = "탐험가끼리 물건을 사고팔 수 있게 이어 주는 곳이지. 문을 열면 제일 먼저 알려 주겠네.",
	},
	{
		building = "현상수배소", id = "BountyClerk", title = "현상금 관리인", name = "카일 블랙번", torso = Color3.fromRGB(128, 44, 40),
		greet = "게시판에 붙은 얼굴들 잘 봐 둬. 언젠가 네 앞에 나타날 놈들이니까.",
		info = "위험한 몬스터나 범죄자 목에 현상금을 건다. 의뢰는 곧 받기 시작한다.",
	},
	{
		building = "도서관", id = "Librarian", title = "사서", name = "오르벨", torso = Color3.fromRGB(60, 92, 70),
		action = "도감을 본다",
		greet = "쉿, 여긴 조용히 하는 곳입니다. 무슨 책을 찾으시나요?",
		info = "던전에서 쓰러뜨린 마물과 손에 넣은 정수가 여기 책에 기록돼요. 책은 빌려 갈 수 없으니 여기서 읽고 가세요. 한 곳의 기록을 다 채우면 정리본을 한 권 드리죠.",
	},
	{
		building = "명예의 전당", id = "HallKeeper", title = "전당지기", name = "늙은 가렛", torso = Color3.fromRGB(196, 160, 72),
		action = "기록을 묻는다",
		greet = "저 받침대 위에 선 자들은 전부 미궁에서 살아 돌아온 자들이지.",
		info = "가장 강한 자, 가장 많이 벤 자, 미궁 끝까지 가장 많이 내려간 자, 그리고 전당에 가장 많이 바친 자. 넷이 저 위에 선다. 기록은 한 시간마다 다시 새기지.",
	},
}

TownNpcs.byId = {}
for _, info in TownNpcs.list do
	TownNpcs.byId[info.id] = info
end

return TownNpcs
