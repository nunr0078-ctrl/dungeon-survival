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
--   · 잿빛산맥 · 용암호수: 이름만 — 몬스터 정보 없음(12-03: 원작에 없으면 빈 구역)
--   · 이프리트: 온몸이 활활 타오르는 불로 덮인 짐승, 액티브 [불타는 가죽]
--   · 밀라로든: 희귀종, 등짝에 거울을 단 아이만 한 다람쥐('뀨우?'). 그 거울에 마력을 넣으면 히든 필드 「불의 거울」로 간다
--
-- 원작 없음·축소 → 설계(12-03 확정): 이프리트 = 지옥불 협곡 가장 깊은 원반의 필드 보스(불기둥·덮치기 패턴, 큰 체력바),
--   필드 배치(가운데 스타트 포인트, 동 지옥불 · 북 망령 · 서 서리 · 남동 용암호수 · 남서 잿빛산맥), 미로 크기·원반 자리,
--   로프 구간 수, 리젠 시간, 잿불낙인·지박령 수치 환산, 땅울림 낙석, 소울이터를 잡으면 6층 포탈이 다시 생길 때까지 열림
local Floor5 = {}

Floor5.NAME = "대마경"
Floor5.ORIGIN = Vector3.new(7200, 0, 0) -- 스타트 포인트 바닥 중심

-- 협곡 미로(GridMaze): 칸 (1..COLS, 1..ROWS), 가운데 칸 = 스타트 포인트
Floor5.COLS = 15
Floor5.ROWS = 15
Floor5.CELL = 56
Floor5.PATH = 20 -- 길 너비(원작 약 10m)
Floor5.WALL_H = 46
Floor5.ASH_H = 96 -- 잿빛산맥은 벽(산)이 훨씬 높다
Floor5.START_R = 46
Floor5.HALF = Floor5.COLS * Floor5.CELL / 2

-- 필드(가운데에서 본 방향, 도: 동 0 · 남 90 · 북 −90). 원작 이름
Floor5.FIELDS = {
	START = { name = "스타트 포인트" },
	HELLFIRE = { name = "지옥불 협곡", from = -50, to = 50 },
	WRAITH = { name = "망령의 협곡", from = -130, to = -50 },
	FROST = { name = "서리협곡", from = 130, to = 230 },
	LAVA = { name = "용암호수", from = 50, to = 90 },
	ASH = { name = "잿빛산맥", from = 90, to = 130 },
}

-- 원반 지형(칸 덩어리): c, r = 왼쪽 위 칸, w×h. role: mirror(거울) · boss · lake · plain
Floor5.DISCS = {
	{ field = "START", c = 7, r = 7, w = 3, h = 3, role = "start" },
	{ field = "HELLFIRE", c = 11, r = 8, w = 2, h = 2, role = "mirror" },
	{ field = "HELLFIRE", c = 12, r = 5, w = 2, h = 2, role = "mirror" },
	{ field = "HELLFIRE", c = 12, r = 11, w = 2, h = 2, role = "mirror" },
	{ field = "HELLFIRE", c = 14, r = 7, w = 2, h = 3, role = "boss" }, -- 이프리트
	{ field = "WRAITH", c = 8, r = 4, w = 2, h = 2, role = "mirror" },
	{ field = "WRAITH", c = 5, r = 3, w = 2, h = 2, role = "mirror" },
	{ field = "WRAITH", c = 10, r = 2, w = 2, h = 2, role = "mirror" },
	{ field = "WRAITH", c = 7, r = 1, w = 3, h = 2, role = "boss" }, -- 소울이터 + 6층 포탈
	{ field = "FROST", c = 3, r = 7, w = 2, h = 2, role = "plain" },
	{ field = "FROST", c = 2, r = 10, w = 2, h = 2, role = "plain" },
	{ field = "FROST", c = 2, r = 4, w = 2, h = 2, role = "plain" },
	{ field = "LAVA", c = 9, r = 11, w = 3, h = 3, role = "lake" },
	{ field = "ASH", c = 5, r = 12, w = 2, h = 2, role = "plain" },
	{ field = "ASH", c = 4, r = 14, w = 2, h = 2, role = "plain" },
}
Floor5.ROPES = 6 -- 길이 끊겨 로프로 건너는 곳(원작)
Floor5.LAVA_TRENCHES = 10 -- 지옥불 협곡 길가의 용암 낭떠러지(원작 묘사)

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
}
Floor5.RESPAWN = 35
Floor5.BOSS_RESPAWN = 600
Floor5.MILARODON_CHANCE = 0.08 -- 지옥불 협곡 무리가 리젠될 때 이 확률로 밀라로든(희귀종, 한 번에 하나)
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
	ORIGIN = Vector3.new(7200, 0, 1500),
	HALF = 300,
	MANASTONE_MULT = 2.5,
	ESSENCE_MULT = 1.3,
	RESPAWN = 900,
	BERTAS_CHANCE = 0.15, -- 베르타스(희귀종: 클랜도 1년에 한 번 볼까 말까)
}

-- 필드마다 내 화면 조명(설계)
local function light(amb: Color3, out: Color3, bright: number, fog: Color3, fs: number, fe: number, exp: number)
	return {
		Ambient = amb, OutdoorAmbient = out, Brightness = bright, ClockTime = 0, FogColor = fog,
		FogStart = fs, FogEnd = fe, EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0, ExposureCompensation = exp,
	}
end
Floor5.LIGHTING = {
	DEFAULT = light(Color3.fromRGB(92, 62, 56), Color3.fromRGB(100, 66, 58), 0.2, Color3.fromRGB(30, 14, 10), 40, 230, 0.25),
	START = light(Color3.fromRGB(150, 60, 56), Color3.fromRGB(160, 64, 58), 0.3, Color3.fromRGB(60, 14, 12), 50, 260, 0.35), -- 정육점 같은 빨간 조명(원작)
	HELLFIRE = light(Color3.fromRGB(120, 66, 44), Color3.fromRGB(130, 70, 46), 0.25, Color3.fromRGB(60, 20, 8), 30, 200, 0.3),
	WRAITH = light(Color3.fromRGB(60, 62, 80), Color3.fromRGB(64, 66, 86), 0.1, Color3.fromRGB(8, 10, 16), 12, 110, 0.15),
	FROST = light(Color3.fromRGB(96, 116, 140), Color3.fromRGB(104, 124, 150), 0.3, Color3.fromRGB(120, 140, 170), 30, 200, 0.3),
	LAVA = light(Color3.fromRGB(140, 72, 44), Color3.fromRGB(150, 76, 46), 0.3, Color3.fromRGB(80, 28, 10), 40, 260, 0.35),
	ASH = light(Color3.fromRGB(96, 92, 90), Color3.fromRGB(104, 100, 98), 0.2, Color3.fromRGB(58, 56, 56), 20, 150, 0.2),
	MIRROR = light(Color3.fromRGB(150, 80, 50), Color3.fromRGB(170, 90, 56), 0.4, Color3.fromRGB(110, 40, 18), 60, 320, 0.35),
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
	if v.Magnitude < Floor5.START_R + 10 then
		return "START"
	end
	return Floor5.fieldOfAngle(math.deg(math.atan2(v.Y, v.X)))
end

function Floor5.fieldName(id: string?): string
	local f = id and Floor5.FIELDS[id]
	return if f then f.name else Floor5.NAME
end

return Floor5
