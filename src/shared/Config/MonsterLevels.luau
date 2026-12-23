-- 몬스터 레벨 · 레벨 차이 보정 (12-23 사용자 확정: 「메이플스토리 방식」)
--   일반 던전 1층 Lv 1~5 → 10층 Lv 46~50 · 하드 던전은 고블린이 Lv 50부터(일반 레벨 + 49)
--   내 레벨이 많이 낮으면 내가 주는 피해가 줄고, 몬스터 레벨이 많이 낮으면 경험치를 아주 조금만 받는다
-- 근거: 메이플스토리 공식 가이드 「레벨별 데미지 공식 · 레벨별 사냥 경험치 획득량」(maplestory.nexon.com Guide 377)
--   피해(내 레벨 − 몬스터 레벨): +5 이상 120% · 0 = 110% · −5 = 87.5% · 그 아래 1레벨마다 −2.5%p
--   우리 게임에 맞춘 것: 최소 10%는 들어가게(메이플은 0%까지) · 낮은 몬스터 경험치는 메이플(최소 70%)보다 훨씬 세게(사용자 「엄청 조금」)
-- 원작에는 몬스터 레벨이 없고 등급만 있다 → 등급은 그대로 두고 레벨은 층 순서로 새로 매긴 설계값
local Codex = require(script.Parent.Codex)
local Monsters = require(script.Parent.Monsters)

local MonsterLevels = {}

MonsterLevels.FLOOR = {
	[1] = { 1, 5 }, [2] = { 6, 10 }, [3] = { 11, 15 }, [4] = { 16, 20 }, [5] = { 21, 25 },
	[6] = { 26, 30 }, [7] = { 31, 35 }, [8] = { 36, 40 }, [9] = { 41, 45 }, [10] = { 46, 50 },
}
MonsterLevels.HARD_ADD = 49 -- 하드: Lv 1 고블린 → Lv 50
MonsterLevels.MAX = 100
MonsterLevels.ELITE_ADD = 1
MonsterLevels.NAMED_ADD = 3
-- 도감에 없는 몬스터(소환물·환영 등): 등급으로
local BY_GRADE = { [9] = 4, [8] = 9, [7] = 16, [6] = 24, [5] = 31, [4] = 36, [3] = 42, [2] = 48, [1] = 50 }

-- 층 → 그 층 몬스터 id 목록(도감 장 = 층·지역·균열)
local floorMons: { [number]: { string } } = {}
local homeFloor: { [string]: number } = {} -- 여러 층에 나오는 몬스터(고블린·구울·노움)는 가장 낮은 층
for _, ch in Codex.chapters do
	local f = ch.floor or 0
	if MonsterLevels.FLOOR[f] then
		floorMons[f] = floorMons[f] or {}
		for _, id in ch.mons or {} do
			if Monsters.list[id] and not table.find(floorMons[f], id) then
				table.insert(floorMons[f], id)
				homeFloor[id] = math.min(homeFloor[id] or 99, f)
			end
		end
	end
end

local function power(def): number
	return (def.hp or 1) * math.max(1, def.atk or 1)
end

-- 층 안에서는 약한 것부터 센 것까지 레벨을 고르게 나눈다. 보스·수호자·레이드는 그 층 맨 위 레벨
local levels: { [number]: { [string]: number } } = {}
for f, ids in floorMons do
	local lo, hi = MonsterLevels.FLOOR[f][1], MonsterLevels.FLOOR[f][2]
	levels[f] = {}
	local normals = {}
	for _, id in ids do
		local def = Monsters.list[id]
		if def.boss or def.raid or def.rank ~= "normal" then
			levels[f][id] = hi
		else
			table.insert(normals, id)
		end
	end
	table.sort(normals, function(a, b)
		local pa, pb = power(Monsters.list[a]), power(Monsters.list[b])
		return if pa ~= pb then pa < pb else a < b
	end)
	for i, id in normals do
		local k = if #normals > 1 then (i - 1) / (#normals - 1) else 0
		levels[f][id] = math.floor(lo + (hi - lo) * k + 0.5)
	end
end

-- 몬스터 레벨. 나무 허수아비·장치는 nil(레벨 보정 없음)
function MonsterLevels.of(id: string, floor: number?, hard: boolean?): number?
	local def = Monsters.list[id]
	if not def or def.dummy or def.rank == "dummy" or def.rank == "device" then
		return nil
	end
	local f = floor or homeFloor[id]
	local lv = (f and levels[f] and levels[f][id]) or (homeFloor[id] and levels[homeFloor[id]][id]) or BY_GRADE[def.grade or 9] or 5
	if hard then
		lv += MonsterLevels.HARD_ADD
	end
	return math.min(MonsterLevels.MAX, lv)
end

-- 층 권장 레벨 글: 「Lv 6~10」
function MonsterLevels.floorText(floor: number, hard: boolean?): string?
	local r = MonsterLevels.FLOOR[floor]
	if not r then
		return nil
	end
	local add = if hard then MonsterLevels.HARD_ADD else 0
	return string.format("Lv %d~%d", r[1] + add, r[2] + add)
end

-- 내가 주는 피해 배율(메이플 공식 표 그대로, 최소 10%)
local NEAR = { [-1] = 1.053, [-2] = 1.007, [-3] = 0.962, [-4] = 0.918 }
MonsterLevels.MIN_DAMAGE = 0.1
function MonsterLevels.damageMult(my: number, mon: number): number
	local diff = my - mon
	if diff >= 5 then
		return 1.2
	elseif diff >= 0 then
		return 1.1 + diff * 0.02
	elseif diff >= -4 then
		return NEAR[diff]
	end
	return math.max(MonsterLevels.MIN_DAMAGE, 0.875 + (diff + 5) * 0.025)
end

-- 경험치 배율. 내가 높을 때 = 우리 표(10레벨 차이까지 그대로, 그 뒤 1레벨마다 −6%p, 최소 5%)
--   내가 낮을 때 = 메이플 표(20레벨 차이까지 거의 그대로, 그 뒤 급히 줄어 최소 10% — 센 사람이 데려가 키워 주는 것 막기)
function MonsterLevels.expMult(my: number, mon: number): number
	local diff = my - mon
	local a = math.abs(diff)
	if a <= 1 then
		return 1.2
	elseif a <= 4 then
		return 1.1
	elseif a <= 9 then
		return 1.05
	elseif diff > 0 then
		return math.max(0.05, 1 - (diff - 10) * 0.06)
	elseif a <= 20 then
		return 1 - (a - 10) * 0.01
	elseif a <= 35 then
		return 0.7 - (a - 21) * 0.04
	end
	return 0.1
end

-- 이름표 레벨 색(내 레벨과의 차이): 빨강 = 피해가 크게 줆 · 주황 = 조금 줆 · 흰색 = 알맞음 · 회색 = 경험치가 거의 없음
function MonsterLevels.color(my: number, mon: number): string
	local diff = my - mon
	if diff <= -10 then
		return "#E2584C"
	elseif diff <= -5 then
		return "#F0A050"
	elseif diff >= 15 then
		return "#8C8880"
	end
	return "#E8DCC0"
end

return MonsterLevels
