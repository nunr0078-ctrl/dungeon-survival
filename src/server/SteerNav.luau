-- 둥근 장애물(비석 · 큰 기둥)을 돌아가는 간단한 길찾기(12-25, MonsterService nav): 곧장 가는 선이 장애물에 걸리면 그 옆으로 비켜 감
--   posts = { { 가운데(Vector3), 반지름 }, … }. 벽 없는 트인 석실에서만 씀(미로는 GridMaze:nav)
local SteerNav = {}
SteerNav.__index = SteerNav
local V3 = Vector3.new

function SteerNav.new(posts: { { any } })
	return setmetatable({ posts = posts, always = true }, SteerNav) -- always: 가깝고 보여도 이 길찾기를 거침
end

function SteerNav:nextPoint(from: Vector3, to: Vector3, rec: any?): Vector3?
	local dir = V3(to.X - from.X, 0, to.Z - from.Z)
	local len = dir.Magnitude
	if len < 1 then
		return to
	end
	dir /= len
	local body = (rec and rec.def and rec.def.radius) or 2
	local best, bestT, bestR, bestO = nil, math.huge, 0, Vector3.zero
	for _, p in self.posts do
		local c = p[1] :: Vector3
		local o = V3(c.X - from.X, 0, c.Z - from.Z)
		local t = o:Dot(dir)
		local clear = p[2] + body + 0.6
		if t > 0 and t < len and t < bestT and (o - dir * t).Magnitude < clear then
			best, bestT, bestR, bestO = p, t, clear, o
		end
	end
	if not best then
		if rec then
			rec.steer = nil
		end
		return to
	end
	-- 어느 쪽으로 돌지: 장애물이 치우친 반대쪽. 한 번 정하면 다 돌 때까지 그대로(좌우로 갈팡질팡하지 않게)
	local side = V3(-dir.Z, 0, dir.X)
	local s = if bestO:Dot(side) > 0 then -1 else 1
	if rec then
		if rec.steer and rec.steer[1] == best then
			s = rec.steer[2]
		else
			rec.steer = { best, s }
		end
	end
	local d = bestO.Magnitude
	local out = -bestO / math.max(d, 0.1) -- 장애물에서 나를 향하는 쪽
	local along = V3(-out.Z, 0, out.X) -- 둘레를 따라 도는 쪽
	if along:Dot(side) * s < 0 then
		along = -along
	end
	if d < bestR * 1.3 then -- 바로 앞: 둘레를 따라 걸음
		local p = from + along * 7 + out * math.max(0, bestR - d) * 1.5
		return V3(p.X, to.Y, p.Z)
	end
	-- 아직 멀면 접점 쪽으로
	local a = math.asin(math.clamp(bestR / d, 0, 0.98))
	local toC = -out
	local turn = CFrame.fromAxisAngle(Vector3.yAxis, a):VectorToWorldSpace(toC)
	if turn:Dot(side) * s < toC:Dot(side) * s then
		turn = CFrame.fromAxisAngle(Vector3.yAxis, -a):VectorToWorldSpace(toC)
	end
	local p = from + turn * math.max(4, d * math.cos(a))
	return V3(p.X, to.Y, p.Z)
end

function SteerNav:isSafe(_pos: Vector3): boolean
	return true
end

return SteerNav
