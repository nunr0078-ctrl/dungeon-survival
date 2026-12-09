-- 1층 수정동굴 설정 (원작 기준)
-- 원작: 벽·천장에 박힌 수정이 보라빛으로 빛나는 동굴 미로. 들어갈 때마다 지형이 바뀌고 고정 장소가 있다.
-- 가운데 약 30m 공동에 대현자의 기념비(어두운 안전지대), 바깥은 암흑지대 고리.
-- 2층 포탈은 동서남북에 하나씩 네 개, 각자 다른 2층 지역으로 이어진다(원작 12화).
-- 방위 몬스터: 북 고블린 · 동 칼날늑대 · 남 구울 · 서 노움, 중심부는 넷 다.
local Floor1 = {}

Floor1.NAME = "수정동굴"
Floor1.ORIGIN = Vector3.new(3000, 0, 0) -- 동굴 바닥 중심 (광장과 멀리 떨어뜨림). 북쪽 = -Z
Floor1.GRID = 13 -- 칸 수 (홀수: 가운데 칸 = 기념비)
Floor1.CELL = 34 -- 칸 크기(스터드)
Floor1.JITTER = 5 -- 통로 꺾임을 만들려고 칸 중심을 흔드는 정도
Floor1.BEND = 7 -- 통로 중간이 옆으로 휘는 정도
Floor1.TUNNEL_W = { 13, 17 }
Floor1.TUNNEL_H = { 14, 18 }
Floor1.FLOOR_DEPTH = 12
Floor1.WALL_TOP = 36
Floor1.HOLLOW_RADIUS = 44 -- 가운데 공동(약 30m) = 안전지대
Floor1.EXTRA_LOOP = 0.14 -- 미로에 덧붙이는 샛길 비율 (막다른 길은 그대로 많이 남는다)
Floor1.CHAMBER_CHANCE = 0.16 -- 칸이 작은 방처럼 넓어질 확률

-- 칸 고리: 가운데에서 몇 칸 떨어졌는지(체비쇼프 거리)
-- 0~1 = 공동, 2 = 중심부(네 몬스터가 섞임), 3~5 = 방위 구역(수정이 빛남), 6 = 최외곽 암흑지대
Floor1.RING_CENTER = 2
Floor1.RING_OUTER = 6

Floor1.DIRS = { "N", "E", "S", "W" }
Floor1.DIR_NAME = { N = "북", E = "동", S = "남", W = "서" }
Floor1.QUADRANT_MONSTER = { N = "Goblin", E = "BladeWolf", S = "Ghoul", W = "Gnome" }
Floor1.PORTAL_TO = { N = "고블린 숲", E = "짐승의 소굴", S = "망자의 땅", W = "바위사막" }

-- 몬스터 무리: 칸마다 이 확률로 한 무리 (구울은 원작대로 셋이 함께 돌진)
-- 12-10 사용자: 너무 촘촘해서 1/3 수준으로 줄임(0.22 → 0.1, 서너 마리 → 두세 마리), 대신 리젠을 빠르게
Floor1.GROUP_CHANCE = 0.1
Floor1.GROUP_SIZE = { Goblin = { 2, 3 }, Ghoul = { 3, 3 }, Gnome = { 1, 2 }, BladeWolf = { 2, 3 } }
Floor1.GROUP_RESPAWN = 25 -- 무리가 전멸하고 다시 나오기까지(초)
Floor1.TRAPS_PER_GOBLIN_GROUP = { 2, 3 }

-- 원작 고정 장소 3곳 (위치는 판마다 다르지만 항상 나온다)
Floor1.LANDMARKS = { "네모 수정 삼거리", "큰 바위 옆 연못", "이끼 물웅덩이" }

Floor1.CRYSTAL_COLORS = { -- 스스로 빛나는 수정 (진한 보라: 밝으면 하얗게 번진다)
	Color3.fromRGB(122, 78, 214),
	Color3.fromRGB(100, 64, 190),
	Color3.fromRGB(146, 104, 230),
}
Floor1.CLEAR_CRYSTAL = Color3.fromRGB(196, 180, 240) -- 무색에 가까운 반투명 수정

-- 구역별 밝기 (내 화면 조명). 원작: 수정 덕에 횃불이 필요 없을 만큼 밝고, 최외곽은 암흑지대, 기념비 공동도 어둡다
Floor1.AMBIENT_LIT = Color3.fromRGB(96, 80, 142)
Floor1.AMBIENT_HOLLOW = Color3.fromRGB(40, 34, 58)
Floor1.AMBIENT_DARK = Color3.fromRGB(9, 7, 13)
Floor1.LIGHT_COLOR = Color3.fromRGB(165, 120, 255)
Floor1.ALERT_COLOR = Color3.fromRGB(230, 45, 45) -- 계층군주가 소환되면 수정이 붉게 변한다
Floor1.ACTIVE_RANGE = 150 -- 이 거리 안에 플레이어가 없으면 몬스터 AI를 쉰다
Floor1.FIRST_PORTAL_EXP = 30 -- 포탈 첫 개방 보상 (원작은 경험치 2, 우리 경험치 단위로 환산한 임시값)

-- 가운데에서 몇 칸 떨어진 고리인지 (위치로 계산, 칸 흔들림 때문에 대략값)
function Floor1.ringAt(pos: Vector3): number
	local o = Floor1.ORIGIN
	return math.max(math.abs(pos.X - o.X), math.abs(pos.Z - o.Z)) / Floor1.CELL
end

function Floor1.halfSize(): number
	return Floor1.GRID * Floor1.CELL / 2 + 24
end

-- 이 위치가 1층 구역 안인가 (조명·나침반 전환용)
function Floor1.contains(pos: Vector3): boolean
	local o = Floor1.ORIGIN
	local h = Floor1.halfSize() + 30
	return math.abs(pos.X - o.X) <= h and math.abs(pos.Z - o.Z) <= h and pos.Y > o.Y - 30 and pos.Y < o.Y + 80
end

return Floor1
