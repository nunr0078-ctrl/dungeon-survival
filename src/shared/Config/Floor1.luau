-- 1층 수정동굴 설정 (원작 기준)
-- 원작: 벽·천장에 박힌 수정이 보라빛으로 빛나는 동굴 미로. 들어갈 때마다 지형이 바뀌고 고정 장소가 있다.
-- 가운데 약 30m 공동에 대현자의 기념비(어두운 안전지대), 바깥은 암흑지대 고리.
-- 2층 포탈은 동서남북에 하나씩 네 개, 각자 다른 2층 지역으로 이어진다(원작 12화).
-- 방위 몬스터: 북 고블린 · 동 칼날늑대 · 남 구울 · 서 노움, 중심부는 넷 다.
local Floor1 = {}

Floor1.NAME = "수정동굴"
Floor1.ORIGIN = Vector3.new(3000, 0, 0) -- 동굴 바닥 중심 (광장과 멀리 떨어뜨림). 북쪽 = -Z
-- 12-24 사용자 「수정이 박혀 있어서가 아니라, 큰 네모난 넓은 맵 곳곳 천장에 수정처럼 밝은 빛을 내는 게 있어서 수정동굴」 → 맵 틀을 새로 짬
--   큰길 네 갈래(가운데 → 동서남북 비석) + 네모난 방 + 사잇길 + 바깥 암흑지대. 3스터드 ≈ 1m
Floor1.HALF = 390 -- 전체 780 × 780
Floor1.HALL = 45 -- 가운데 공동 반폭(90 네모, 약 30m) = 안전지대
Floor1.AVENUE = 28 -- 큰길 반폭(56). 12-24 사용자 「넓게, 최대한 좁아 보이지 않는 게 포인트」 → 길·천장·문을 넓히고 방 사이 벽을 얇게
Floor1.DARK = 330 -- 가운데에서 이만큼 벗어나면(네모로 잼) 바깥 암흑지대
Floor1.DARK_WALL = 386 -- 암흑지대 바깥벽
Floor1.LANE = 17 -- 사잇길 반폭(34)
Floor1.WIDE_DOOR = 0.62 -- 이웃한 방끼리 벽이 거의 다 트여 이어질 확률
Floor1.SLOTS = { 82, 82, 138 } -- 네 귀퉁이 구역(302 네모)을 가로·세로 셋씩 나누는 칸. 순서는 판마다 섞음 → 82·82 = 작은 방, 82·138 = 길쭉한 방, 138·138 = 큰 방
Floor1.TALL = 48 -- 천장: 큰길·큰 방·가운데
Floor1.LOW = 34 -- 천장: 작은 방·사잇길·암흑지대
Floor1.FLOOR_DEPTH = 12
Floor1.WALL_TOP = 68
Floor1.EMPTY_CHANCE = 0.12 -- 작은 칸이 방 없이 꺾이는 길목만 될 확률
Floor1.EXTRA_LOOP = 0.5 -- 미로에 덧붙이는 샛길 비율

-- 구역 이름: 1~2 = 가운데 둘레(네 몬스터가 섞임), 3~5 = 방위 구역, 6 = 바깥 암흑지대
Floor1.RING_CENTER = 2
Floor1.RING_OUTER = 6

Floor1.DIRS = { "N", "E", "S", "W" }
Floor1.QUADRANT_MONSTER = { N = "Goblin", E = "BladeWolf", S = "Ghoul", W = "Gnome" }
Floor1.PORTAL_TO = { N = "고블린 숲", E = "짐승의 소굴", S = "망자의 땅", W = "바위사막" }

-- 몬스터 무리: 자리마다 이 확률로 한 무리 (구울은 원작대로 셋이 함께 돌진)
-- 12-10 사용자: 너무 촘촘해서 1/3 수준으로 줄임(두세 마리), 대신 리젠을 빠르게. 12-24: 방이 생겨서 「방 하나에 한 무리, 큰 방은 두 무리」로 바꿈
Floor1.GROUP_CHANCE = { big = 1, long = 0.8, small = 0.6, avenue = 0.4, dark = 0.4 }
Floor1.GROUP_SIZE = { Goblin = { 2, 3 }, Ghoul = { 3, 3 }, Gnome = { 1, 2 }, BladeWolf = { 2, 3 } }
Floor1.GROUP_RESPAWN = 25 -- 무리가 전멸하고 다시 나오기까지(초)
Floor1.TRAPS_PER_GOBLIN_GROUP = { 2, 3 }

-- 원작 고정 장소 3곳 (위치는 판마다 다르지만 항상 나온다)
--   네모 수정 삼거리 · 큰 바위 옆 연못 · 이끼 물웅덩이(server/CaveGenerator 가 만든다)

-- 빛 줄기 색(정점 색에 곱해짐: 틈 속 빛 / 수정 조각 / 바위 판)
Floor1.CRYSTAL_COLORS = { -- 네모 수정(삼거리 표지)
	Color3.fromRGB(122, 78, 214),
	Color3.fromRGB(100, 64, 190),
	Color3.fromRGB(146, 104, 230),
}
Floor1.VEIN = {
	core = Color3.fromRGB(206, 190, 255), shard = Color3.fromRGB(214, 200, 255), rock = Color3.fromRGB(205, 188, 180),
	dead = Color3.fromRGB(128, 126, 118), -- 암흑지대: 죽어서 잿빛
	hall = Color3.fromRGB(120, 150, 190), -- 가운데 공동: 희미하고 차가운 빛
}

-- 구역별 밝기 (내 화면 조명). 원작: 수정 덕에 횃불이 필요 없을 만큼 밝고, 최외곽은 암흑지대, 기념비 공동도 어둡다
Floor1.AMBIENT_LIT = Color3.fromRGB(192, 176, 168) -- 12-24: 온통 보라던 것(96,80,142)을 바위 색으로. 보라는 빛 줄기가 닿는 데만
Floor1.AMBIENT_HOLLOW = Color3.fromRGB(62, 66, 84)
Floor1.AMBIENT_DARK = Color3.fromRGB(26, 30, 32)
Floor1.LIGHT_COLOR = Color3.fromRGB(190, 174, 255)
Floor1.ALERT_COLOR = Color3.fromRGB(230, 45, 45) -- 계층군주가 소환되면 수정이 붉게 변한다
Floor1.ACTIVE_RANGE = 150 -- 이 거리 안에 플레이어가 없으면 몬스터 AI를 쉰다
Floor1.FIRST_PORTAL_EXP = 30 -- 포탈 첫 개방 보상 (원작은 경험치 2, 우리 경험치 단위로 환산한 임시값)

-- 가운데에서 네모로 잰 거리
function Floor1.boxDist(pos: Vector3): number
	local o = Floor1.ORIGIN
	return math.max(math.abs(pos.X - o.X), math.abs(pos.Z - o.Z))
end

-- 구역: "HALL" 가운데 공동 / "DARK" 바깥 암흑지대 / "LIT" 그 사이
function Floor1.zoneAt(pos: Vector3): string
	local d = Floor1.boxDist(pos)
	return if d <= Floor1.HALL then "HALL" elseif d >= Floor1.DARK - 4 then "DARK" else "LIT"
end

function Floor1.halfSize(): number
	return Floor1.HALF + 6
end

-- 이 위치가 1층 구역 안인가 (조명·나침반 전환용)
function Floor1.contains(pos: Vector3): boolean
	local o = Floor1.ORIGIN
	local h = Floor1.halfSize() + 30
	return math.abs(pos.X - o.X) <= h and math.abs(pos.Z - o.Z) <= h and pos.Y > o.Y - 30 and pos.Y < o.Y + 80
end

return Floor1
