-- 몬스터 자리 돌려쓰기(12-23 사용자 「몬스터가 한 구역에 몰려 나온다 · 계속 고정된 곳에서 나온다」)
--   자리 목록 중 일부만 채워 두고, 무리가 쓰러지면 비어 있는 다른 자리에서 다시 나온다
--   고를 때: 플레이어 가까이(NEAR)는 피하고, 후보 몇 개 중 다른 무리와 가장 멀리 떨어진 자리(고르게 퍼지게)
-- 자리 = Vector3 또는 { pos = Vector3, … }
local Players = game:GetService("Players")

local SpawnPool = {}
SpawnPool.__index = SpawnPool
SpawnPool.FILL = 0.85 -- 처음에 채우는 비율(나머지는 옮겨 다닐 빈자리)
SpawnPool.NEAR = 45 -- 플레이어가 이 안에 있으면 그 자리엔 안 나온다
SpawnPool.TRIES = 6

local function posOf(spot): Vector3
	return if typeof(spot) == "Vector3" then spot else spot.pos
end

local function nearPlayer(pos: Vector3): boolean
	for _, p in Players:GetPlayers() do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r and (r.Position - pos).Magnitude < SpawnPool.NEAR then
			return true
		end
	end
	return false
end

function SpawnPool.new(spots: { any })
	return setmetatable({ spots = spots, used = {} :: { [number]: boolean } }, SpawnPool)
end

-- 빈자리 번호 하나를 골라 차지한다. avoid = 방금 비운 자리(다른 데가 있으면 안 고름)
function SpawnPool:take(avoid: number?): number?
	local free, close = {}, {}
	for i, s in self.spots do
		if not self.used[i] and i ~= avoid then
			table.insert(if nearPlayer(posOf(s)) then close else free, i)
		end
	end
	local pick = nil
	if #free > 0 then
		local best = -1
		for _ = 1, math.min(SpawnPool.TRIES, #free) do
			local i = free[math.random(#free)]
			local d = math.huge
			for j in self.used do
				d = math.min(d, (posOf(self.spots[i]) - posOf(self.spots[j])).Magnitude)
			end
			if d > best then
				pick, best = i, d
			end
		end
	elseif avoid and not self.used[avoid] then
		pick = avoid
	elseif #close > 0 then
		pick = close[math.random(#close)]
	end
	if pick then
		self.used[pick] = true
	end
	return pick
end

-- 처음 채우기: fn(자리, 번호)
function SpawnPool:fill(fn: (any, number) -> ())
	local n = math.max(1, math.floor(#self.spots * SpawnPool.FILL + 0.5))
	if #self.spots == 0 then
		return
	end
	for _ = 1, n do
		local i = self:take()
		if i then
			fn(self.spots[i], i)
		end
	end
end

-- 무리가 쓰러진 뒤: 그 자리를 비우고 새 자리를 고른다
function SpawnPool:move(i: number): (any, number)
	self.used[i] = nil
	local k = self:take(i) or i
	self.used[k] = true
	return self.spots[k], k
end

return SpawnPool
