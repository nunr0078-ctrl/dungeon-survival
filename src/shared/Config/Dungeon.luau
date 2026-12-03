-- 던전 한 판(런) 설정. 12-03 변경: 한 판 최대 1시간(이곳저곳 돌며 파밍), 층은 같은 서버 안 구역(포탈 이동)
--   나가는 법: 포탈 근처에서 「던전이 끝날 때까지 기다리기」(원작: 층이 닫힐 때까지 기다려야 도시로 돌아감) → 바로 귀환
--   1시간이 다 돼도 손실 없이 귀환(12-03: 1시간 꽉 채워 해도 되게). 5층 보스 뒤 귀환 포탈은 없앰
local Dungeon = {}

Dungeon.RUN_TIME = 60 * 60 -- 한 판 최대 시간(초). 끝나면 광장으로 귀환(손실 없음)
Dungeon.TIMEOUT_LOSS = 0
-- 층 길이 기준(초) — 제한 시간이 아니다(원작처럼 원하는 층에서 계속 사냥해도 됨).
-- 쭉 내려가면 1시간 안에 10층까지 깨지게(약 50분) 맵을 만들 때 쓰는 목표(설계). 3층은 필드 8곳이라 길게
Dungeon.FLOOR_TARGET = { 180, 240, 420, 300, 360, 300, 300, 180, 300, 420 }

-- 층 이름(원작). 2층은 지역 넷, 1층 포탈 비석 방위로 갈린다
Dungeon.FLOOR_NAME = { "수정동굴", "", "순례자의 길", "천공의 탑", "대마경", "대해", "암흑대륙", "여명의 땅", "별무덤", "심연" }
Dungeon.REGIONS = {
	[2] = { N = "고블린 숲", E = "짐승의 소굴", S = "망자의 땅", W = "바위사막" },
	[7] = { DARK = "암흑대륙", ICE = "아이스록" }, -- 7층: 6층 항로의 끝 → 암흑대륙 / 그랜드록 동쪽 빙해 → 아이스록
}

-- 쓰러짐(하드코어, 12-02 확정): 15초 안에 파티원이 일으켜 세우지 않으면 광장 귀환 + 이번 판 파밍물 전부 그 자리에 떨굼
Dungeon.DOWNED_TIME = 15
Dungeon.REVIVE_HOLD = 2.5 -- 일으켜 세우기 누르고 있는 시간
Dungeon.REVIVE_HP = 0.3 -- 일어나면 최대 체력의 이만큼
Dungeon.LOOT_LIFE = 120 -- 떨군 파밍물이 바닥에 남는 시간(초)

function Dungeon.floorName(floor: number, region: string?): string
	local regions = Dungeon.REGIONS[floor]
	if regions and region and regions[region] then
		return regions[region]
	end
	return Dungeon.FLOOR_NAME[floor] or ""
end

return Dungeon
