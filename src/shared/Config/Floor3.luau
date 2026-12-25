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
	clearingR = 68, -- 한가운데 첨탑과 4층 포탈 빈터
	treeSpacing = 26, -- 12-25 시안: 12 → 26, 대신 한 그루를 크게(약 1,140그루 → 260그루)
	movingEvery = 12, -- 움직이는 나무(원작): 이 간격마다 근처 나무 몇 그루가 슬그머니 자리를 옮긴다
	movingCount = 4,
}

-- 마녀의 오두막 꽃밭: 층과 따로 떨어진 곳(12-25)
Floor3.GARDEN = { ORIGIN = Vector3.new(-4200, 0, -7000), r = 64 }
-- 강철바위 언덕의 오로라와 눈(12-25 사용자: 언덕에서만, 언덕에 가면 언제나). 언덕 가운데에서 r 안쪽, 서 있는 높이 low(비탈 아래) → high(언덕 위)로 올라갈수록 펼쳐진다. 모양은 client/AuroraFx
Floor3.AURORA = { r = 436, low = 5, high = 38 }

-- 오크 군락지 제단(원작: 오크 대전사의 마석 777개 → 12-03 확정 7개)
Floor3.ALTAR = { stones = 7, reform = 300 } -- reform = 영웅 셋이 다 쓰러지면 석상이 다시 굳는 시간(설계)

-- 필드마다 내 화면 조명(클라이언트 client/Floor3Fx 가 부드럽게 섞음). 원작: 3층은 대개 너무 어두워 분간하기 어렵다. 색은 12-25 시안 자리 1~20
--   2층과 같은 방식: 시각은 낮(14시)으로 두고 해를 약하게(밤 시각이면 하늘 그림이 꺼짐)
--   band · haze = 하늘 아래쪽을 안개 색으로 덮는 정도(0~1): band 지평선 위 12도까지 · haze 머리 위까지 옅어지며(마녀의 숲)
--   hand = 손불 { 밝기, 거리, 색 }
local rgb = Color3.fromRGB
local HAND = rgb(255, 214, 170)
local function light(amb: Color3, bright: number, top: Color3, fog: Color3, fogStart: number, fogEnd: number, expo: number, o: any)
	return {
		Ambient = amb, OutdoorAmbient = amb, Brightness = bright, ColorShift_Top = top, ColorShift_Bottom = Color3.new(),
		ClockTime = 14, GeographicLatitude = 28, FogColor = fog, FogStart = fogStart, FogEnd = fogEnd, ExposureCompensation = expo,
		EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0.35,
		band = o.band or 1, haze = o.haze or 0, hand = o.hand or { 0.5, 26, HAND },
	}
end
Floor3.LIGHTING = {
	DEFAULT = light(rgb(96, 104, 130), 0.75, rgb(40, 56, 104), rgb(24, 30, 48), 30, 420, 0.15, { band = 0.9 }),
	N = light(rgb(84, 112, 94), 0.7, rgb(36, 92, 66), rgb(20, 37, 31), 18, 280, 0.15, { band = 1, haze = 0.25 }), -- 습지: 풀빛 물안개
	E = light(rgb(102, 122, 158), 1, rgb(56, 92, 160), rgb(27, 38, 64), 90, 1000, 0.2, { band = 0.55, hand = { 0.4, 24, HAND } }), -- 고지대: 3층이 한눈에
	S = light(rgb(66, 68, 56), 0.35, rgb(56, 58, 24), rgb(38, 40, 22), 12, 215, 0.1, { band = 1, hand = { 0.9, 32, HAND } }), -- 강어귀: 지평선에 깔린 누런 풀빛 안개
	W = light(rgb(114, 98, 122), 0.8, rgb(124, 72, 84), rgb(56, 47, 66), 40, 460, 0.15, { band = 0.3 }), -- 비탈길: 지는 빛(지평선 노을이 보이게 띠를 옅게)
	TEMPLE = light(rgb(112, 122, 144), 1, rgb(80, 104, 150), rgb(27, 35, 51), 30, 340, 0.15, { band = 0.9 }), -- 사원: 차고 흰 빛
	ORC = light(rgb(86, 76, 80), 0.45, rgb(84, 52, 32), rgb(35, 27, 30), 30, 360, 0.12, { band = 0.9, hand = { 0.35, 24, HAND } }), -- 군락지: 빛은 모닥불이 맡음
	REED = light(rgb(114, 112, 120), 0.8, rgb(70, 70, 92), rgb(30, 34, 51), 30, 400, 0.15, { band = 0.9 }),
	WITCH = light(rgb(90, 80, 108), 0.5, rgb(84, 62, 130), rgb(80, 62, 100), 8, 124, 0.12, { band = 1, haze = 1, hand = { 0.55, 26, HAND } }), -- 숲: 몇 걸음 앞만 보이는 보랏빛 안개
	GARDEN = light(rgb(142, 138, 124), 2.3, rgb(255, 214, 150), rgb(186, 196, 160), 70, 460, 0.05, { band = 0, hand = { 0, 20, HAND } }), -- 꽃밭: 밖과 정반대로 따뜻한 낮
	COTTAGE = light(rgb(98, 78, 64), 0.25, rgb(120, 80, 40), rgb(150, 158, 126), 60, 420, 0.05, { band = 0, hand = { 0.1, 20, HAND } }), -- 오두막 안: 벽난로 빛
}
local function sky(ft: number, bk: number, lf: number, rt: number, up: number, dn: number): { [string]: string }
	local id = "rbxassetid://%d"
	return { SkyboxFt = id:format(ft), SkyboxBk = id:format(bk), SkyboxLf = id:format(lf), SkyboxRt = id:format(rt), SkyboxUp = id:format(up), SkyboxDn = id:format(dn) }
end
Floor3.SKY = { -- tools/sky_floor2.py (L3 · G3)
	F3 = sky(72827319689855, 124517173814989, 96057828976699, 81401683072046, 114278382023253, 102770480539303),
	F3E = sky(118994433329911, 100098736130527, 107052684745649, 121657201793927, 70664638689218, 102770480539303), -- 강철바위 언덕: 같은 하늘, 별만 잘게(L3 의 fine)
	F3G = sky(120537027896027, 82641729657525, 130384787158385, 122258888376286, 131265857716005, 133243116526099),
}
-- 지형 재질 색을 3층에 있는 동안 내 화면에서만 바꿈(SetMaterialColor 는 맵 전체에 걸리지만, 클라이언트에서 부르면 그 사람 화면에만 — 떠나면 되돌림). 다른 층이 쓰는 재질도 여기 적으면 이 층 색으로 쓸 수 있다
Floor3.PALETTE = {
	Sandstone = rgb(92, 82, 77), -- 비탈길 · 갈대밭 마른 흙(2층에서는 붉은 절벽)
	Slate = rgb(112, 100, 91), -- 그 위 밟힌 길(1층에서는 다진 바닥)
	Ground = rgb(78, 71, 56), -- 그냥 땅(2층에서는 풀빛 숲 흙)
	Limestone = rgb(122, 135, 156), -- 강철바위 언덕에만 쓰는 재질: 눈 덮인 강철빛 바위(2층에서는 검은 절벽)
}
Floor3.WIND = { E = Vector3.new(16, 0, 5), W = Vector3.new(9, 0, 2) } -- 나머지는 바람 없음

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

-- 이 자리의 화면 조명 이름: 필드 · DEFAULT(필드 사이) · GARDEN · COTTAGE
function Floor3.lookAt(pos: Vector3): string
	if Floor3.inGarden(pos) then
		local o = Floor3.GARDEN.ORIGIN
		return if math.abs(pos.X - o.X) < 13.4 and math.abs(pos.Z - o.Z + 16) < 11.6 then "COTTAGE" else "GARDEN"
	end
	local id = Floor3.fieldAt(pos)
	if not id and (rel(pos) - Floor3.FIELDS.E.at).Magnitude < 436 then -- 언덕을 오르는 비탈부터 언덕 빛
		id = "E"
	end
	return id or "DEFAULT"
end

-- 강철바위 언덕에 얼마나 올라와 있나 0~1(오로라와 눈)
function Floor3.auroraAt(pos: Vector3): number
	local A = Floor3.AURORA
	if (rel(pos) - Floor3.FIELDS.E.at).Magnitude > A.r then
		return 0
	end
	local t = math.clamp((pos.Y - Floor3.ORIGIN.Y - A.low) / (A.high - A.low), 0, 1)
	return t * t * (3 - 2 * t)
end

function Floor3.fieldName(id: string?): string
	local f = id and Floor3.FIELDS[id]
	return if f then f.name else Floor3.NAME
end

return Floor3
