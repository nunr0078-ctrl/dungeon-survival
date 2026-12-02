-- 2층 설정. 1층 포탈 비석 방위마다 다른 지역으로 이어진다(원작 12화).
--   북 고블린 숲 · 동 짐승의 소굴 · 남 망자의 땅 · 서 바위사막 (지금은 고블린 숲부터)
-- 층은 같은 서버 안 구역: 지역마다 광장·1층과 멀리 떨어진 자리에 만든다. 북쪽 = -Z
--
-- 고블린 숲 원작 근거 (나무위키 설정/미궁, 원작 12·13·14·163화, 영문 위키 Second Floor·Bestiary)
--   · 밤처럼 어둡지만 은하수처럼 흩뿌려진 빛(높은 천장)이 있어 2층 중 밝은 편. 가로등 없는 골목 정도, 낮에도 더 밝아지지 않음
--   · 도착 지점 둘레에 반경 50m쯤 빈터, 뒤에 1층으로 돌아가는 포탈(언제든 사용)
--   · 길이 따로 없는 숲(나무·덤불·맨땅). 나무는 망치로 쳐도 껍질만 벗겨질 만큼 단단함
--   · 덫은 지형 특성: 어딜 가나 수도 없이 깔려 있고 낙엽에 덮여 있음. 돌로 맞히면 쇳소리(쇠 덫)
--   · 고블린은 숲 곳곳의 토끼굴 같은 구멍에서 기어나온다(리젠)
--   · 고블린은 열댓 마리씩 뭉쳐 다니고, 가끔 변이종(고블린 검사·고블린 궁수)이 섞임
--     (13화 실제 무리: 고블린 8 + 검사 1 / 고블린 8 + 검사 2 + 궁수 2)
--   · 포탈 비석 8개, 하나가 열리면 나머지는 돌덩이 → 후발 팀은 최외곽부를 크게 돌며 찾는다
--   · 숲 외곽부에는 홉고블린(7등급)이 나온다. 3층과 거리가 가장 짧은 루트
local Floor2 = {}

Floor2.REGIONS = {
	N = {
		name = "고블린 숲",
		origin = Vector3.new(0, 0, -3000),
		width = 600, -- 동서(X)
		length = 600, -- 남북(Z)
		arrivalRadius = 40, -- 도착 빈터(원작 반경 50m, 맵 축소에 맞춰 줄임)
		outskirts = 90, -- 가장자리에서 이 거리 안 = 외곽부(홉고블린·포탈 비석)
		steles = 8,
		treeSpacing = 12,
		treeChance = 0.6,
		bushes = 220, -- 덤불(원작: 덤불 속에서 저격)
		traps = 200, -- 숲 전체에 흩어진 쇠 덫(낙엽에 덮임)
		trapSafe = 10, -- 도착 지점 바로 옆엔 덫을 두지 않는다(들어오자마자 밟지 않게)
		holes = 12, -- 고블린 굴(무리가 나오는 곳)
		holeMinDist = 120, -- 도착 지점에서 이 거리 밖에만
		pack = { Goblin = { 8, 12 }, GoblinSword = { 0, 2 }, GoblinArcher = { 0, 2 } }, -- 열댓 마리 + 가끔 변이종
		hobSpots = 6, -- 외곽부 홉고블린 자리
		hob = { Hobgoblin = { 1, 1 } },
		respawn = 45,
	},
}

-- 내 화면 조명(클라이언트): 가로등 없는 골목 정도, 은하수 같은 빛이 흩뿌려진 높은 천장
Floor2.LIGHTING = {
	N = {
		Ambient = Color3.fromRGB(58, 66, 84),
		OutdoorAmbient = Color3.fromRGB(70, 80, 104),
		Brightness = 0.4,
		ClockTime = 0,
		FogColor = Color3.fromRGB(10, 14, 24),
		FogStart = 60,
		FogEnd = 300,
		EnvironmentDiffuseScale = 0.2,
		EnvironmentSpecularScale = 0,
		ExposureCompensation = 0.3,
	},
}

function Floor2.contains(dir: string, pos: Vector3): boolean
	local r = Floor2.REGIONS[dir]
	if not r then
		return false
	end
	local o = r.origin
	return math.abs(pos.X - o.X) <= r.width / 2 + 40 and math.abs(pos.Z - o.Z) <= r.length / 2 + 40
		and pos.Y > o.Y - 40 and pos.Y < o.Y + 120
end

-- 이 위치가 2층 어느 지역인가(없으면 nil)
function Floor2.regionAt(pos: Vector3): string?
	for dir in Floor2.REGIONS do
		if Floor2.contains(dir, pos) then
			return dir
		end
	end
	return nil
end

return Floor2
