-- 3층 순례자의 길 설정 (12-03). 층은 같은 서버 안 구역: 광장·1층·2층과 멀리 떨어진 자리에 한 장의 넓은 맵. 북쪽 = -Z
--
-- 원작 근거 (나무위키 설정/미궁·몬스터, 원작 51·53·54~63·66·115·163·457·790화)
--   · 2층 어느 루트로 가든 3층에서 다시 합쳐진다. 이전 층과 비교가 안 될 만큼 넓어 필드마다 이름이 따로 있다
--   · 루트마다 스타트 포인트가 다르다: 고블린 숲 → 녹빛꼬리 습지 / 짐승의 소굴 → 강철바위 언덕 / 망자의 땅 → 칠흑의 강어귀
--     (바위사막 → 황혼의 비탈길은 2층 작업 때 정한 연결)
--   · 다른 루트 탐험가를 만나려면 길을 따라 한가운데 4층 포탈(마녀의 숲 중심)로 가야 한다
--   · 강철바위 언덕: 고지대, 3층 전역이 한눈에 들어온다. 8등급 웜스톤(상태 이상 「저체온증」)·아이언팔콘·강철언덕 수호병,
--     7등급 아이안트로(무리 생활, 넉백 면역 액티브 「균형추」)
--   · 오크 군락지: 강철바위 언덕 다음. 3층에서 몬스터 수가 가장 많고 8등급 이상만 나온다(난이도 3층 두 번째).
--     8등급 오크 전사(피지컬이 뛰어남)·궁수·주술사, 7등급 오크 대전사. 한가운데 제단에 오크 대전사의 마석 777개를 바치면
--     제단 뒤 석상 껍질이 벗겨지며 5등급 오크 히어로 셋(고대 영웅 데니쉬·벨타·타루가스)이 깨어난다.
--     오크 히어로 패시브 「영웅의 길」: 체력 50% 아래면 모든 저항·방어 상승 / 「거대화」
--   · 칠흑의 강어귀: 망자의 땅 루트 스타트 포인트. 수십 갈래로 흐르는 옅은 도랑, 거무죽죽한 강어귀에 시궁창 냄새.
--     8등급 프로그맨(「미끈한 점액」: 공격이 미끄러져 빗나감, 뛰어올라 피함)·프로그맨 주술사
--   · 녹빛꼬리 습지: 고블린 숲 루트 스타트 포인트. 8등급 리자드맨·리자드맨 척후병(「열 감지」: 은신해도 찾아냄)
--   · 조각 사원: 녹빛꼬리 습지와 붙은 필드. 무너진 석조 건물 잔해, 조각상은 목이 전부 부러져 있다 — 원작 몬스터는 7등급 「무명 조각상」 하나(12-25 다시 찾아 넣음)
--   · 가시갈대 밭: 마녀의 숲 서쪽. 어깨까지 오는 가시갈대, 지형지물 없이 평평 — 원작에 몬스터 없음
--   · 황혼의 비탈길: 이름만 있다 — 원작에 몬스터 없음(12-03: 원작에 없으면 빈 구역으로 둔다)
--   · 마녀의 숲: 4층 포탈을 둘러싼 거대한 숲. 사냥터로는 쓸모없어 지나가기만 하는 곳.
--     들어서면 필드 효과 「방향치」·「환청」·「환각」·「통각강화」. 가시덤불에 덩굴이 뱀처럼 감겼고, 움직이는 나무가 있다.
--     「마녀의 눈」: 한자리에 오래 머물면 7등급 카니바로가 나타난다. 숲에 오래 있을수록 그 시간이 짧아진다(첫날 약 1시간 → 7일째 약 10분)
--     카니바로: 마녀의 숲에서만 나오는 인간형 언데드, 지능이 높고 석궁을 쓴다. 투명한 지뢰를 깔고 사냥개를 부른다.
--       한 번 정한 사냥감은 끝까지 쫓는다
--     하프 트롤(7등급): 마녀의 숲에서만, 2.5m, 페어리(요정) 무리를 스토킹한다
--     드라이어드(8등급): 마녀의 숲에 굉장히 낮은 확률로, 「매혹」
--     마녀의 오두막: 마녀의 숲 유일한 안전지대. 무작위 자리에 일정 간격으로 생겨 8시간 유지, 안에선 필드 효과가 꺼지고 몬스터가 안 나온다
--
-- 원작 없음 → 설계: 필드 크기·배치(12-03 확정: 가운데 숲, 바깥 네 방향 도착 필드, 사이에 군락지·사원·갈대밭),
--   지형 모양, 몬스터 생김새·수치·패턴, 통각강화 +30%, 마녀의 눈 2분 → 최소 40초(12-03 확정),
--   제단 마석 7개(12-03 확정: 777개 축소, 오크 로드는 뺌), 오두막 유지·간격, 움직이는 나무 주기
local Floor3 = {}

Floor3.NAME = "순례자의 길"
Floor3.ORIGIN = Vector3.new(-4200, 0, -4600)
Floor3.RADIUS = 1060 -- 맵 반경. 바깥과 서쪽 두 모서리는 바위산

-- 필드: at = 중심(ORIGIN 기준 X, Z), r = 반경. 어느 필드인지는 「중심까지 거리 / 반경」이 가장 작은 쪽(마녀의 숲은 반경 안이면 무조건)
Floor3.FIELDS = {
	WITCH = { name = "마녀의 숲", at = Vector2.new(0, 0), r = 270 },
	N = { name = "녹빛꼬리 습지", at = Vector2.new(0, -770), r = 330 },
	E = { name = "강철바위 언덕", at = Vector2.new(790, 0), r = 320, height = 44 },
	S = { name = "칠흑의 강어귀", at = Vector2.new(0, 780), r = 330 },
	W = { name = "황혼의 비탈길", at = Vector2.new(-800, 0), r = 300 },
	TEMPLE = { name = "조각 사원", at = Vector2.new(560, -580), r = 240 },
	ORC = { name = "오크 군락지", at = Vector2.new(590, 590), r = 250 },
	REED = { name = "가시갈대 밭", at = Vector2.new(-430, 0), r = 190 },
}
-- 바위산(설계): 서쪽 두 모서리
Floor3.MOUNTAINS = { { at = Vector2.new(-760, -700), r = 430 }, { at = Vector2.new(-760, 700), r = 430 } }

-- 도착 지점(2층 지역 → 3층). at = ORIGIN 기준 X, Z / face = 바라보는 쪽(맵 안쪽)
Floor3.ARRIVALS = {
	N = { field = "N", at = Vector2.new(0, -990), face = Vector2.new(0, 1) },
	E = { field = "E", at = Vector2.new(1000, 0), face = Vector2.new(-1, 0) },
	S = { field = "S", at = Vector2.new(150, 965), face = Vector2.new(0, -1) },
	W = { field = "W", at = Vector2.new(-1000, 0), face = Vector2.new(1, 0) },
}

-- 몬스터 무리(필드별). spots = 무리 자리 수, packs 중 하나를 고른다. 원작에 몬스터가 없는 필드는 비워 둔다
-- 12-10 사용자: 너무 촘촘해서 1/3 수준으로(자리 수 절반쯤 + 무리 크기 줄임), 대신 리젠 60 → 35초
Floor3.SPAWNS = {
	N = { spots = 6, packs = {
		{ Lizardman = { 2, 3 }, LizardScout = { 0, 1 } },
		{ Lizardman = { 1, 2 }, LizardScout = { 1, 1 } },
	} },
	S = { spots = 6, packs = {
		{ Frogman = { 2, 3 }, FrogShaman = { 0, 1 } },
		{ Frogman = { 1, 2 }, FrogShaman = { 1, 1 } },
	} },
	E = { spots = 6, packs = {
		{ Wormstone = { 1, 1 } },
		{ IronFalcon = { 1, 2 } },
		{ SteelGuard = { 1, 2 } },
		{ SteelGuard = { 1, 1 }, Wormstone = { 1, 1 } },
		{ Iantro = { 2, 3 } }, -- 7등급, 무리 생활(원작)
	} },
	ORC = { spots = 9, packs = { -- 몬스터 수가 가장 많은 곳(원작) — 줄여도 여기가 가장 많다
		{ OrcWarrior = { 2, 2 }, OrcArcher = { 0, 1 }, OrcShaman = { 0, 1 } },
		{ OrcGreatWarrior = { 1, 1 }, OrcWarrior = { 1, 1 } },
		{ OrcArcher = { 1, 2 }, OrcWarrior = { 1, 1 } },
		{ OrcGreatWarrior = { 1, 1 }, OrcShaman = { 1, 1 }, OrcWarrior = { 1, 1 } },
	} },
	WITCH = { spots = 3, packs = { { HalfTroll = { 1, 1 } } } }, -- 하프 트롤은 혼자 떠돈다(설계)
	TEMPLE = { spots = 7, packs = { { NamelessStatue = { 1, 1 } }, { NamelessStatue = { 1, 2 } } } }, -- 석상인 척 서 있다가 가까이 가면 깨어난다(12-25 사용자 「4번 넣는데 대충 넣어만 둬」)
}
Floor3.DRYAD_CHANCE = 0.12 -- 드라이어드: 마녀의 숲 한 자리에 리젠 때마다 이 확률로(원작: 굉장히 낮은 확률)
Floor3.RESPAWN = 35

-- 마녀의 숲 필드 효과
Floor3.WITCH = {
	painAmp = 1.3, -- 통각강화: 받는 피해 +30%(설계)
	eyeStart = 120, -- 마녀의 눈: 처음엔 2분 한자리에 있으면 카니바로(12-03 확정)
	eyeMin = 40, -- 가장 짧을 때 40초(12-03 확정)
	eyeShrink = 10, -- 숲에 1분 있을 때마다 이만큼(초) 짧아진다(설계)
	eyeMoveR = 10, -- 이만큼 벗어나면 「한자리」가 아니다
	carnivaroDist = 46, -- 카니바로가 나타나는 거리(안개 너머)
	hutLife = 300, -- 마녀의 오두막 유지(초, 설계: 원작 8시간)
	hutWarn = 50, -- 닫히기 이만큼 전부터 장작불이 꺼져 간다
	hutGap = 120, -- 사라진 뒤 다음 오두막까지(설계)
	hutGuests = 5, -- 다섯 명까지(원작)
	hutSites = 6, -- 빛나는 나무가 설 수 있는 빈터 수
	clearingR = 60, -- 한가운데 첨탑과 4층 포탈 빈터
	treeSpacing = 26, -- 12-25 시안: 12 → 26, 대신 한 그루를 크게(약 1,140그루 → 260그루)
	movingEvery = 12, -- 움직이는 나무(원작): 이 간격마다 근처 나무 몇 그루가 슬그머니 자리를 옮긴다
	movingCount = 4,
}

-- 마녀의 오두막 꽃밭: 층과 따로 떨어진 곳(12-25)
Floor3.GARDEN = { ORIGIN = Vector3.new(-4200, 0, -7000), r = 64 }
-- 은빛 홀씨: 사람이 처음 들어온 뒤 first 초 사이에 한 번, 그 뒤로는 again 초 사이(한 판이 길어야 1시간 → 한 판에 한 번쯤)
Floor3.SILVER = { dur = 72, first = { 200, 420 }, again = { 2100, 2700 } }

-- 오크 군락지 제단(원작: 오크 대전사의 마석 777개 → 12-03 확정 7개)
Floor3.ALTAR = { stones = 7, reform = 300 } -- reform = 영웅 셋이 다 쓰러지면 석상이 다시 굳는 시간(설계)

-- 필드마다 내 화면 조명(설계). 원작: 3층은 대개 너무 어두워 분간하기 어렵다
local function light(amb: Color3, out: Color3, bright: number, fog: Color3, fogStart: number, fogEnd: number, expo: number)
	return {
		Ambient = amb, OutdoorAmbient = out, Brightness = bright, ClockTime = 0,
		FogColor = fog, FogStart = fogStart, FogEnd = fogEnd,
		EnvironmentDiffuseScale = 0.15, EnvironmentSpecularScale = 0, ExposureCompensation = expo,
	}
end
Floor3.LIGHTING = {
	DEFAULT = light(Color3.fromRGB(56, 58, 66), Color3.fromRGB(62, 64, 74), 0.3, Color3.fromRGB(18, 18, 22), 40, 260, 0.2),
	N = light(Color3.fromRGB(50, 62, 46), Color3.fromRGB(58, 70, 50), 0.25, Color3.fromRGB(22, 28, 18), 30, 200, 0.2),
	E = light(Color3.fromRGB(64, 70, 82), Color3.fromRGB(74, 80, 94), 0.4, Color3.fromRGB(26, 30, 38), 80, 620, 0.25), -- 고지대: 멀리까지 보인다
	S = light(Color3.fromRGB(40, 38, 36), Color3.fromRGB(46, 42, 40), 0.15, Color3.fromRGB(12, 11, 10), 20, 150, 0.1),
	W = light(Color3.fromRGB(84, 60, 62), Color3.fromRGB(98, 66, 64), 0.35, Color3.fromRGB(64, 36, 40), 50, 340, 0.25), -- 황혼빛(설계)
	TEMPLE = light(Color3.fromRGB(66, 64, 62), Color3.fromRGB(74, 72, 68), 0.3, Color3.fromRGB(30, 30, 30), 40, 260, 0.2),
	ORC = light(Color3.fromRGB(76, 56, 42), Color3.fromRGB(84, 62, 46), 0.3, Color3.fromRGB(34, 22, 16), 40, 280, 0.2), -- 화톳불빛
	REED = light(Color3.fromRGB(70, 66, 50), Color3.fromRGB(78, 72, 54), 0.3, Color3.fromRGB(34, 30, 20), 40, 240, 0.2),
	WITCH = light(Color3.fromRGB(46, 38, 56), Color3.fromRGB(50, 40, 62), 0.1, Color3.fromRGB(14, 10, 20), 6, 72, 0.05), -- 짙은 안개
}

local function rel(pos: Vector3): Vector2
	return Vector2.new(pos.X - Floor3.ORIGIN.X, pos.Z - Floor3.ORIGIN.Z)
end
Floor3.rel = rel

function Floor3.toWorld(v: Vector2, y: number?): Vector3
	return Vector3.new(Floor3.ORIGIN.X + v.X, Floor3.ORIGIN.Y + (y or 0), Floor3.ORIGIN.Z + v.Y)
end

function Floor3.contains(pos: Vector3): boolean
	local v = rel(pos)
	return v.Magnitude <= Floor3.RADIUS + 60 and pos.Y > Floor3.ORIGIN.Y - 40 and pos.Y < Floor3.ORIGIN.Y + 160
end

function Floor3.inGarden(pos: Vector3): boolean
	local o = Floor3.GARDEN.ORIGIN
	return (pos.X - o.X) ^ 2 + (pos.Z - o.Z) ^ 2 < (Floor3.GARDEN.r + 60) ^ 2 and math.abs(pos.Y - o.Y) < 160
end

-- 이 자리가 어느 필드인가(필드 밖 빈 땅이면 nil = 그냥 순례자의 길)
function Floor3.fieldAt(pos: Vector3): string?
	local v = rel(pos)
	local w = Floor3.FIELDS.WITCH
	if (v - w.at).Magnitude <= w.r then
		return "WITCH"
	end
	local best, bestK = nil, 1.05
	for id, f in Floor3.FIELDS do
		if id ~= "WITCH" then
			local k = (v - f.at).Magnitude / f.r
			if k < bestK then
				best, bestK = id, k
			end
		end
	end
	return best
end

function Floor3.fieldName(id: string?): string
	local f = id and Floor3.FIELDS[id]
	return if f then f.name else Floor3.NAME
end

return Floor3
