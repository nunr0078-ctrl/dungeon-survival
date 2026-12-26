-- 5층 대마경 설정 (12-03). 층은 같은 서버 안 구역: 다른 층과 멀리 떨어진 자리에 한 장의 협곡 미로. 북쪽 = -Z
--
-- 원작 근거 (나무위키 설정/미궁·몬스터·정수)
--   · 오픈 월드 구조, 클랜 규모 사냥이 원활한 계층. 처음 온 사람은 업적으로 영혼력 +20
--   · 길이 복잡해 여러 갈래 길만이 아니라 길이 끊겨 로프를 타고 넘어가야 하는 곳도 있다
--   · 미로처럼 얽힌 좁은 길목들 사이에 스타트 포인트처럼 넓은 원반 형태의 지형이 나타난다
--   · 몬스터들이 필드마다 자리한 거울에서 리젠되어 협곡으로 풀려난다
--   · 스타트 포인트: 안전지대, 늘 캠핑장 같은 모습, 정육점처럼 빨간 조명
--   · 지옥불 협곡: 열기 때문에 덥다. 필드 효과 [지옥불 협곡] → 상태 이상 [잿불낙인]: 모든 소모 값 1.5배, 화염 내성 −30.
--     10m 정도 너비의 길, 미궁의 어둠, 용암이 흘러 강한 열기를 내뿜는 낭떠러지.
--     몬스터: 8등급 불의 망자 · 7등급 밀라로든(희귀종)·레드머드 · 6등급 스톤번 · 5등급 이프리트·헬 프레임
--   · 망령의 협곡: 6층과 이어진 네 루트 중 하나, 6층에 가장 가깝다. 어둠 너머에서 망령 계열 몬스터가 울부짖는다.
--     필드 효과 [망령의 협곡]: 몇 분 주기로 땅이 흔들린다. 상태 이상 [지박령]: 어둠 내성·물리 내성 −100.
--     몬스터: 8등급 타락한 피조물 · 6등급 커스스톤 · 5등급 혈원귀·다키리온·소울이터
--   · 소울이터: 희귀종. 6층으로 가려면 꼭 잡고 넘어가야 하는 몬스터. 영혼기병을 소환한다. 미궁이 열렸을 때 한 마리만
--   · 서리협곡: 얼음 속성 딜러와 시너지가 좋은 정수가 여럿 드롭된다 — 몬스터 정보 없음
--   · 스타트 포인트는 쟁반처럼 넓적한 바위 하나, 거기서 네 방향으로 미끄럼틀이 뻗음 · 절벽에 난 동굴로 들어가는 필드도 있음
--   · 검은 이끼: 지옥불 협곡 바위에 붙어 있고 밀라로든이 있는 곳은 사라짐
--   · 잿빛산맥 · 용암호수 · 망자의 제단(포탈): 이름만. 나무위키 최신판 = 「불의 거울」 안쪽 땅(12-26 사용자 「나무위키 최신판따라가」)
--   · 이프리트: 온몸이 활활 타오르는 불로 덮인 짐승, 액티브 [불타는 가죽]
--   · 밀라로든: 희귀종, 등짝에 거울을 단 아이만 한 다람쥐('뀨우?'). 그 거울에 마력을 넣으면 히든 필드 「불의 거울」로 간다
--
-- 원작 없음·축소 → 설계: 이프리트 = 지옥불 협곡 가장 깊은 원반의 필드 보스(불기둥·덮치기 패턴, 큰 체력바),
--   필드 배치(가운데 스타트 포인트, 동 지옥불 · 북 망령 · 서 서리 · 남 깨진 거울), 미로 크기·원반 자리,
--   로프 구간 수, 리젠 시간, 잿불낙인·지박령 수치 환산, 땅울림 낙석, 소울이터를 잡으면 6층 포탈이 다시 생길 때까지 열림
--   깨진 거울 협곡(12-26 사용자 「가로 하자, 가 괜찮네」): 6층으로 가는 네 갈래 가운데 이름이 안 나온 하나를 우리가 지음. 몬스터는 옆 협곡에서 몇 마리만 새어 나옴
local Floor5 = {}

Floor5.NAME = "대마경"
Floor5.ORIGIN = Vector3.new(7200, 0, 0) -- 스타트 포인트 바닥 중심

-- 협곡 미로(GridMaze): 칸 (1..COLS, 1..ROWS), 가운데 칸 = 스타트 포인트
Floor5.COLS = 15
Floor5.ROWS = 15
Floor5.CELL = 56
Floor5.PATH = 28 -- 길 너비(원작 약 10m)
Floor5.WALL = 21 -- 칸 가운데에서 절벽 판을 세우는 선까지(판은 여기서 길 쪽으로 2~8 나옴)
Floor5.WALL_H = 46
-- 스타트 포인트: 협곡 벽 꼭대기 높이의 쟁반 바위 + 네 방향 미끄럼틀. 둘레 5×5 칸은 네 협곡의 어귀가 부채꼴로 벌어진 골짜기(시안 3)
Floor5.TRAY = { r = 66, y = 56, slide = 74, block = { 6, 6, 5, 5 }, pit = 133, tip = 59.4 } -- tip: 협곡 사이로 뻗어 온 바위 등성이의 끝(가운데에서 x = z = tip)
Floor5.START_R = 100 -- 안전지대: 바위 위와 미끄럼틀 위쪽(높이 SAFE_Y 위)
Floor5.SAFE_Y = 20
Floor5.HALF = Floor5.COLS * Floor5.CELL / 2
Floor5.START_PITCH = 7 -- 도착했을 때 카메라가 올려다보는 각도(도): 천장 구멍과 쏟아지는 빛이 첫눈에 들어오게

-- 필드(가운데에서 본 방향, 도: 동 0 · 남 90 · 북 −90). 원작 이름
Floor5.FIELDS = {
	START = { name = "스타트 포인트" },
	HELLFIRE = { name = "지옥불 협곡", from = -50, to = 50 },
	WRAITH = { name = "망령의 협곡", from = -130, to = -50 },
	FROST = { name = "서리협곡", from = 130, to = 230 },
	SHARD = { name = "깨진 거울 협곡", from = 50, to = 130 },
}

-- 원반 지형(칸 덩어리): c, r = 왼쪽 위 칸, w×h. role: mirror(거울) · boss · lake · plain
Floor5.DISCS = {
	{ field = "HELLFIRE", c = 12, r = 8, w = 2, h = 2, role = "mirror" },
	{ field = "HELLFIRE", c = 12, r = 5, w = 2, h = 2, role = "mirror" },
	{ field = "HELLFIRE", c = 12, r = 11, w = 2, h = 2, role = "mirror" },
	{ field = "HELLFIRE", c = 14, r = 7, w = 2, h = 3, role = "boss" }, -- 이프리트
	{ field = "WRAITH", c = 8, r = 3, w = 2, h = 2, role = "mirror" },
	{ field = "WRAITH", c = 5, r = 3, w = 2, h = 2, role = "mirror" },
	{ field = "WRAITH", c = 10, r = 2, w = 2, h = 2, role = "mirror" },
	{ field = "WRAITH", c = 7, r = 1, w = 3, h = 2, role = "boss" }, -- 소울이터 + 6층 포탈
	{ field = "FROST", c = 3, r = 7, w = 2, h = 2, role = "lake" }, -- 얼어붙은 호수
	{ field = "FROST", c = 2, r = 10, w = 2, h = 2, role = "camp" }, -- 버려진 야영지
	{ field = "FROST", c = 2, r = 4, w = 2, h = 2, role = "beast" }, -- 얼음 속 짐승
	{ field = "SHARD", c = 8, r = 13, w = 2, h = 2, role = "burst" }, -- 터져 버린 거울
	{ field = "SHARD", c = 5, r = 12, w = 2, h = 2, role = "leak" }, -- 조각 틈으로 망령이 새어 나옴
	{ field = "SHARD", c = 11, r = 13, w = 2, h = 2, role = "leak" }, -- 조각 틈으로 지옥불이 새어 나옴
}
Floor5.ROPES = 6 -- 길이 끊겨 로프로 건너는 곳(원작)
Floor5.LAVA_ROADS = 6 -- 지옥불 협곡의 용암 낭떠러지 길(원작 묘사): 길 한쪽이 꺼지고 맞은편 절벽에서 용암이 떨어짐
Floor5.ABYSS_Y = -26 -- 낭떠러지 밑(용암 · 어둠)

-- 거울에서 리젠되는 무리(원작 몬스터, 구성·수는 설계) — 12-10 사용자: 무리 크기 줄이고 리젠 60 → 35초
Floor5.PACKS = {
	HELLFIRE = {
		{ FireDead = { 2, 2 } },
		{ FireDead = { 1, 2 }, RedMud = { 1, 1 } },
		{ RedMud = { 1, 1 }, StoneBurn = { 0, 1 } },
		{ StoneBurn = { 1, 1 }, FireDead = { 1, 1 } },
		{ HellFlame = { 1, 1 }, FireDead = { 0, 1 } },
	},
	WRAITH = {
		{ CorruptCreature = { 2, 2 } },
		{ CurseStone = { 1, 1 }, CorruptCreature = { 1, 1 } },
		{ BloodWraith = { 1, 1 }, CorruptCreature = { 0, 1 } },
		{ Darkirion = { 1, 1 }, CorruptCreature = { 0, 1 } },
		{ CurseStone = { 1, 1 } },
	},
	-- 깨진 거울 협곡: 조각 틈으로 옆 협곡 것이 한두 마리씩(12-26)
	SHARD_W = { { CorruptCreature = { 1, 2 } }, { BloodWraith = { 1, 1 } } },
	SHARD_E = { { FireDead = { 1, 2 } }, { RedMud = { 1, 1 } } },
}
Floor5.SHARD_RESPAWN = 60
Floor5.RESPAWN = 35
Floor5.BOSS_RESPAWN = 600
Floor5.MILARODON_CHANCE = 0.08 -- 지옥불 협곡 무리가 리젠될 때 이 확률로 밀라로든(희귀종, 한 번에 하나)
Floor5.MOSS_R = 60 -- 밀라로든 둘레 이만큼의 검은 이끼가 사라짐
Floor5.MIRROR_ITEM_LIFE = 120 -- 떨어진 밀라로든의 거울이 남아 있는 시간

-- 필드 효과(원작 수치를 우리 수치로 환산)
Floor5.EMBER_BRAND = { costMult = 1.5, fireRes = -0.2 } -- [잿불낙인]: 소모 값 1.5배(원작 그대로), 화염 내성 −30 → 받는 화염 피해 +20%
Floor5.BOUND_SPIRIT = { physRes = -0.2, darkRes = -0.25 } -- [지박령]: 어둠·물리 내성 −100 → 받는 물리 +20%·어둠 +25%
Floor5.QUAKE = { every = { 90, 150 }, rocks = 6, radius = 5, mult = 0.12, warn = 1.2 } -- [망령의 협곡] 땅울림 + 낙석(설계)
Floor5.LAVA_DAMAGE = 0.07 -- 용암 위: 0.5초마다 최대 체력의 7%(화염)
Floor5.CHASM_DAMAGE = 0.12

-- 히든 필드 불의 거울(원작: 밀라로든의 거울 너머 이면세계, 오픈 월드, 스타트 포인트는 드넓은 황야)
--   [이면세계]: 마석 드롭률 대폭·정수 드롭률 소폭 증가, 나침반이 듣지 않는다, 몬스터 리젠에 하루(→ 15분, 설계)
Floor5.MIRROR = {
	ORIGIN = Vector3.new(7200, 0, 2000),
	HALF = 450,
	MANASTONE_MULT = 2.5,
	ESSENCE_MULT = 1.3,
	RESPAWN = 900,
	BERTAS_CHANCE = 0.15, -- 베르타스(희귀종: 클랜도 1년에 한 번 볼까 말까)
	-- 안쪽 자리(ORIGIN 에서 x, z). 남 = 도착하는 황야, 가운데 = 검은 불꽃의 숲, 북 = 잿빛산맥, 동 = 용암호수와 망자의 제단
	START = { 0, 372 }, HOUSE = { -96, 40 }, STELE = { 24, -64 }, LAKE = { 268, -40, 150 }, ALTAR = { 300, -92 }, ASH_Z = -190,
}
Floor5.ZONES = { WASTE = "불의 거울 · 황야", FOREST = "불의 거울 · 검은 불꽃 숲", ASH = "불의 거울 · 잿빛산맥", LAKE = "불의 거울 · 용암호수", CELLAR = "불의 거울 · 지하실" }
-- 안쪽 땅 이름(그 자리의 빛과 공기)
function Floor5.mirrorZone(pos: Vector3): string
	local M = Floor5.MIRROR
	local x, z = pos.X - M.ORIGIN.X, pos.Z - M.ORIGIN.Z
	if pos.Y < M.ORIGIN.Y - 24 then
		return "CELLAR"
	elseif Vector2.new(x - M.LAKE[1], z - M.LAKE[2]).Magnitude < M.LAKE[3] + 16 then
		return "LAKE"
	elseif z < M.ASH_Z + 18 * math.sin(x * 0.02) then
		return "ASH"
	elseif z < 205 + 16 * math.sin(x * 0.024 + 1) then
		return "FOREST"
	end
	return "WASTE"
end

-- 하늘(tools/sky_floor5.py): A = 앞 · 뒤, B = 왼 · 오른, Up = 위. 협곡은 절벽 위로 보이는 하늘, 불의 거울은 붉은 하늘과 불타는 숲 지평선
local function sky(a: number, b: number, up: number)
	local s = "rbxassetid://%d"
	return { SkyboxFt = s:format(a), SkyboxBk = s:format(a), SkyboxLf = s:format(b), SkyboxRt = s:format(b), SkyboxUp = s:format(up), SkyboxDn = s:format(up) }
end
Floor5.SKY = {
	HELLFIRE = sky(72412049831210, 132234533805690, 83074689485357), WRAITH = sky(96380882348490, 89310464780357, 89306772303766),
	FROST = sky(88140749279733, 81197543704114, 102348181288783), SHARD = sky(118433920408458, 102083762110668, 138632732768613),
	WASTE = sky(90317429857301, 101684963593583, 108399440144493), ASH = sky(76367417865920, 127511982255970, 70897918231264),
}
Floor5.SKY.DEN = Floor5.SKY.HELLFIRE
Floor5.SKY.START, Floor5.SKY.FOREST, Floor5.SKY.LAKE, Floor5.SKY.CELLAR = Floor5.SKY.HELLFIRE, Floor5.SKY.WASTE, Floor5.SKY.HELLFIRE, Floor5.SKY.WASTE -- 용암호수는 벼랑 위로 주홍 연기가 오르는 어두운 하늘(시안 20)

-- 필드마다 내 화면 조명(설계)
local function light(amb: Color3, out: Color3, bright: number, fog: Color3, fs: number, fe: number, exp: number)
	return {
		Ambient = amb, OutdoorAmbient = out, Brightness = bright, ClockTime = 14, FogColor = fog, -- 해는 끄고(밝기 0) 시각만 낮: 밤이면 하늘 그림이 새까맣게 나옴
		FogStart = fs, FogEnd = fe, EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0, ExposureCompensation = exp,
	}
end
local rgb = Color3.fromRGB
Floor5.LIGHTING = { -- 시안(자리 1~24)의 색에 맞춤. 스튜디오에서 재어 고침(12-26: 게임 화면과 시안의 밝기 · 색을 나란히 재서)
	START = light(rgb(72, 37, 42), rgb(72, 37, 42), 0, rgb(26, 6, 7), 60, 420, 0), -- 천장 구멍에서 쏟아지는 붉은 빛(원작 「정육점처럼 빨간 조명」)
	HELLFIRE = light(rgb(147, 118, 107), rgb(147, 118, 107), 0, rgb(46, 22, 13), 46, 300, 0),
	DEN = light(rgb(116, 97, 88), rgb(116, 97, 88), 0, rgb(112, 47, 14), 30, 240, 0), -- 이프리트의 잠자리(시안 7): 바위는 어둡고 먼 데가 주홍빛으로 물듦. 자리는 서버가 Workspace.Floor5 의 DenAt · DenHalf 에 적음
	WRAITH = light(rgb(120, 124, 130), rgb(120, 124, 130), 0, rgb(23, 32, 44), 26, 230, 0.05),
	FROST = light(rgb(136, 143, 162), rgb(136, 143, 162), 0, rgb(72, 94, 118), 40, 310, 0.05),
	SHARD = light(rgb(152, 149, 162), rgb(152, 149, 162), 0, rgb(36, 33, 46), 36, 270, 0.05),
	WASTE = light(rgb(176, 140, 128), rgb(176, 140, 128), 0, rgb(50, 20, 16), 80, 620, 0),
	FOREST = light(rgb(140, 126, 126), rgb(140, 126, 126), 0, rgb(54, 24, 22), 56, 450, 0),
	ASH = light(rgb(166, 170, 180), rgb(166, 170, 180), 0, rgb(134, 144, 152), 46, 420, 0),
	LAKE = light(rgb(104, 92, 88), rgb(104, 92, 88), 0, rgb(72, 38, 20), 70, 420, 0),
	CELLAR = light(rgb(92, 78, 70), rgb(92, 78, 70), 0, rgb(18, 9, 7), 20, 120, 0),
}
Floor5.LIGHTING.DEFAULT = Floor5.LIGHTING.HELLFIRE
Floor5.LIGHTING.MIRROR = Floor5.LIGHTING.WASTE
local COOL, WARM = rgb(206, 220, 236), rgb(255, 210, 168)
Floor5.HAND = { -- 손불: 밝기 · 닿는 거리 · 색
	START = { 0.08, 24, WARM }, HELLFIRE = { 0.12, 26, WARM }, DEN = { 0.12, 26, WARM }, WRAITH = { 0.16, 26, COOL }, FROST = { 0.08, 24, COOL }, SHARD = { 0.12, 26, COOL },
	WASTE = { 0.08, 26, WARM }, FOREST = { 0.10, 26, WARM }, ASH = { 0.05, 24, COOL }, LAKE = { 0.06, 24, WARM }, CELLAR = { 0.2, 22, WARM },
}

function Floor5.rel(pos: Vector3): Vector2
	return Vector2.new(pos.X - Floor5.ORIGIN.X, pos.Z - Floor5.ORIGIN.Z)
end

function Floor5.contains(pos: Vector3): boolean
	local v = Floor5.rel(pos)
	local h = Floor5.HALF + 40
	return math.abs(v.X) < h and math.abs(v.Y) < h and pos.Y > Floor5.ORIGIN.Y - 60 and pos.Y < Floor5.ORIGIN.Y + 160
end

function Floor5.inMirror(pos: Vector3): boolean
	local M = Floor5.MIRROR
	local h = M.HALF + 40
	return math.abs(pos.X - M.ORIGIN.X) < h and math.abs(pos.Z - M.ORIGIN.Z) < h and pos.Y > M.ORIGIN.Y - 60 and pos.Y < M.ORIGIN.Y + 160
end

-- 방향(도)으로 필드 고르기
function Floor5.fieldOfAngle(deg: number): string
	local a = deg
	while a < -180 do
		a += 360
	end
	while a >= 180 do
		a -= 360
	end
	for id, f in Floor5.FIELDS do
		if f.from then
			local lo, hi = f.from, f.to
			if (a >= lo and a < hi) or (a + 360 >= lo and a + 360 < hi) then
				return id
			end
		end
	end
	return "HELLFIRE"
end

-- 이 자리가 어느 필드인가(층 밖이면 nil)
function Floor5.fieldAt(pos: Vector3): string?
	if not Floor5.contains(pos) then
		return nil
	end
	local v = Floor5.rel(pos)
	if math.max(math.abs(v.X), math.abs(v.Y)) < Floor5.TRAY.pit + 8 then -- 골짜기 어귀는 모두 스타트 포인트(안전지대는 바위 위만: Floor5Service)
		return "START"
	end
	return Floor5.fieldOfAngle(math.deg(math.atan2(v.Y, v.X)))
end

function Floor5.fieldName(id: string?): string
	local f = id and Floor5.FIELDS[id]
	return if f then f.name else Floor5.NAME
end

return Floor5
