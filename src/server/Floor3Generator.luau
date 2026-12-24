-- 3층 순례자의 길 생성기 (원작 근거·설계 구분은 Config/Floor3.luau 머리말)
-- 한 장의 넓은 맵: 가운데 마녀의 숲(4층 포탈), 바깥 네 방향에 도착 필드, 그 사이에 오크 군락지·조각 사원·가시갈대 밭.
-- 바깥 둘레와 서쪽 두 모서리는 바위산. 도착 지점에서 숲 가장자리까지는 흙길(원작: 길을 따라 한가운데 4층 포탈로 간다)
-- 돌려주는 land: folder, arrivals[dir] = {pos, start, face}, spots[field] = {Vector3}, portalPos, hutSites, trees(Model),
--   altar = {part, statue(Parts), heroSpots}, groundAt, rng
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor3 = require(ReplicatedStorage.Shared.Config.Floor3)

local Floor3Generator = {}
local terrain = Workspace.Terrain

-- 지형 재질: SetMaterialColor 는 맵 전체에 걸리므로 다른 층이 안 쓰는 재질만 색을 바꾼다
local MAT = {
	BASE = Enum.Material.Ground, -- 그냥 땅·흙길(2층 고블린 숲 바닥과 같은 색)
	N = Enum.Material.Grass, -- 녹빛 이끼(이 층 전용)
	E = Enum.Material.Concrete, -- 강철빛 바위(이 층 전용)
	S = Enum.Material.Snow, -- 검은 펄(이 층 전용)
	W = Enum.Material.Sandstone, -- 붉은 비탈(짐승의 소굴 붉은 절벽과 같은 재질·색)
	TEMPLE = Enum.Material.Salt, -- 빛바랜 돌바닥(이 층 전용)
	ORC = Enum.Material.Asphalt, -- 밟아 다진 흙(이 층 전용). 12-25 자갈 섞인 흙결로 바꿈 — 돌길(Cobblestone)은 2층 망자의 땅이 씀
	REED = Enum.Material.Ground,
	WITCH = Enum.Material.Mud, -- 축축한 흙(짐승의 소굴 바닥과 같은 재질·색)
	ROCK = Enum.Material.Rock, -- 바위산(다른 층 바위벽과 같은 재질·색)
}

local function newPart(props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

-- 장식: 부딪히지도 쿼리되지도 않는 가벼운 파트
local function deco(props): Part
	props.CanCollide = if props.CanCollide == nil then false else props.CanCollide
	props.CanQuery = false
	props.CanTouch = false
	props.CastShadow = if props.CastShadow == nil then false else props.CastShadow
	return newPart(props)
end

local W = Floor3.toWorld
local function v2(p: Vector3): Vector2
	return Floor3.rel(p)
end

function Floor3Generator.generate(seed: number)
	local rng = Random.new(seed)
	local O = Floor3.ORIGIN
	local R = Floor3.RADIUS
	local F = Floor3.FIELDS
	local WITCH = Floor3.WITCH

	local old = Workspace:FindFirstChild("Floor3")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Floor3"
	local function sub(name: string): Folder
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = folder
		return f
	end
	local decoF = sub("Decor")
	local treesF = sub("WitchTrees")

	---------------------------------------------------------------- 땅
	terrain:SetMaterialColor(MAT.N, Color3.fromRGB(64, 78, 46))
	terrain:SetMaterialColor(MAT.E, Color3.fromRGB(86, 92, 104))
	terrain:SetMaterialColor(MAT.S, Color3.fromRGB(32, 30, 28))
	terrain:SetMaterialColor(MAT.TEMPLE, Color3.fromRGB(128, 124, 116))
	terrain:SetMaterialColor(MAT.ORC, Color3.fromRGB(82, 66, 52))
	local span = 2 * R + 260
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, 100, 0)), Vector3.new(span, 220, span), Enum.Material.Air)
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, -6, 0)), Vector3.new(span, 12, span), MAT.BASE)
	for _, id in { "N", "S", "TEMPLE", "ORC", "E", "W", "REED", "WITCH" } do
		local f = F[id]
		terrain:FillCylinder(CFrame.new(W(f.at, -3)), 6, f.r * 1.08, MAT[id])
	end
	task.wait()

	-- 강철바위 언덕: 고지대(원작: 3층 전역이 한눈에). 가장자리는 절벽, 숲·군락지·사원 쪽으로 비탈길
	local E = F.E
	local hE = E.height
	local plateauR = E.r * 0.95
	terrain:FillCylinder(CFrame.new(W(E.at, (hE - 6) / 2)), hE + 6, plateauR, MAT.E)
	for k = 0, 35 do -- 들쭉날쭉한 절벽 가장자리
		local a = k / 36 * math.pi * 2
		local rr = plateauR + rng:NextNumber(-10, 6)
		local p = E.at + Vector2.new(math.cos(a), math.sin(a)) * rr
		terrain:FillBall(W(p, hE - rng:NextNumber(8, 18)), rng:NextNumber(14, 24), MAT.E)
	end
	local function ramp(from: Vector2, dirV: Vector2, length: number, width: number)
		local n = 30
		for i = 0, n do
			local t = i / n
			local top = hE * (1 - t) + 0.5
			local p = from + dirV * (t * length)
			local c = W(p, (top - 6) / 2)
			terrain:FillBlock(CFrame.lookAt(c, c + Vector3.new(dirV.X, 0, dirV.Y)), Vector3.new(width, top + 6, length / n + 6), MAT.E)
		end
	end
	local rampDirs = {}
	for _, target in { F.WITCH.at, F.ORC.at, F.TEMPLE.at } do
		local d = (target - E.at).Unit
		table.insert(rampDirs, d)
		ramp(E.at + d * (plateauR - 6), d, 150, 34)
	end
	task.wait()

	-- 황혼의 비탈길: 서쪽으로 갈수록 높아지는 긴 비탈(설계)
	local slopeTop = 58
	for i = 0, 40 do
		local x = -480 - i * 15
		local hgt = slopeTop * (i / 40)
		terrain:FillBlock(CFrame.new(W(Vector2.new(x, 0), (hgt - 6) / 2)), Vector3.new(16, hgt + 6, 720), MAT.W)
	end
	task.wait()

	-- 바위산: 맵 바깥 둘레 + 서쪽 두 모서리
	local noiseSeed = rng:NextNumber(0, 100)
	local cell = 32
	local made = 0
	for gx = -R - 120, R + 120, cell do
		for gz = -R - 120, R + 120, cell do
			local v = Vector2.new(gx, gz)
			local nz = math.noise(gx / 170, gz / 170, noiseSeed)
			local wall = v.Magnitude > R + nz * 50
			if not wall then
				for _, m in Floor3.MOUNTAINS do
					if (v - m.at).Magnitude < m.r + nz * 70 then
						wall = true
						break
					end
				end
			end
			if wall then
				local hgt = 80 + (math.noise(gx / 90, gz / 90, noiseSeed + 7) + 1) * 45
				terrain:FillBlock(CFrame.new(W(v, hgt / 2 - 8)), Vector3.new(cell + 2, hgt + 16, cell + 2), MAT.ROCK)
				made += 1
				if made % 250 == 0 then
					task.wait()
				end
			end
		end
	end
	task.wait()

	---------------------------------------------------------------- 땅 높이·흙길
	local groundParams = RaycastParams.new()
	groundParams.FilterType = Enum.RaycastFilterType.Include
	groundParams.FilterDescendantsInstances = { terrain }
	local function groundAt(p: Vector3): Vector3
		local hit = Workspace:Raycast(Vector3.new(p.X, O.Y + 150, p.Z), Vector3.new(0, -220, 0), groundParams)
		return if hit then hit.Position else Vector3.new(p.X, O.Y, p.Z)
	end
	local function groundV(v: Vector2): Vector3
		return groundAt(W(v))
	end

	-- 칠흑의 강어귀: 수십 갈래 옅은 도랑과 검은 물(원작)
	local S = F.S
	local blackWater = Color3.fromRGB(14, 13, 12)
	local function water(cf: CFrame, size: Vector3, color: Color3, shape: Enum.PartType?)
		deco({
			Name = "Water", Shape = shape or Enum.PartType.Block, Size = size, CFrame = cf,
			Material = Enum.Material.SmoothPlastic, Color = color, Reflectance = 0.18, Transparency = 0.05, Parent = decoF,
		})
	end
	local lagoon = S.at + Vector2.new(-170, 150)
	terrain:FillCylinder(CFrame.new(W(lagoon, 0)), 5, 95, Enum.Material.Air)
	water(CFrame.new(W(lagoon, -1.6)) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.3, 190, 190), blackWater, Enum.PartType.Cylinder)
	for _ = 1, 30 do
		local p = S.at + Vector2.new(rng:NextNumber(-S.r * 0.85, S.r * 0.85), rng:NextNumber(-S.r * 0.9, S.r * 0.2))
		local heading = Vector2.new(rng:NextNumber(-0.35, 0.15), 1).Unit
		local w = rng:NextNumber(4, 7)
		for _ = 1, 16 do
			heading = (heading + Vector2.new(rng:NextNumber(-0.35, 0.35), rng:NextNumber(-0.05, 0.15))).Unit
			if heading.Y < 0.2 then
				heading = Vector2.new(heading.X, 0.4).Unit
			end
			local nextP = p + heading * 10
			if (nextP - S.at).Magnitude > S.r * 1.05 or nextP.Magnitude > R - 30 then
				break
			end
			local mid = (p + nextP) / 2
			local c = W(mid, 0)
			local look = CFrame.lookAt(c, c + Vector3.new(heading.X, 0, heading.Y))
			terrain:FillBlock(look, Vector3.new(w, 4, 11), Enum.Material.Air)
			water(look * CFrame.new(0, -1.4, 0), Vector3.new(w - 0.4, 0.2, 10.6), blackWater)
			p = nextP
		end
	end
	task.wait()

	-- 녹빛꼬리 습지: 녹빛 웅덩이(설계)
	local N = F.N
	local murky = Color3.fromRGB(58, 70, 38)
	local pools = {}
	for _ = 1, 34 do
		local p = N.at + Vector2.new(rng:NextNumber(-N.r * 0.85, N.r * 0.85), rng:NextNumber(-N.r * 0.8, N.r * 0.85))
		local r = rng:NextNumber(5, 13)
		if math.abs(p.X) > r + 8 and (p - N.at).Magnitude < N.r then -- 가운데 흙길은 비운다
			terrain:FillCylinder(CFrame.new(W(p, -0.5)), 3, r, Enum.Material.Air)
			water(CFrame.new(W(p, -1.3)) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.3, r * 2, r * 2), murky, Enum.PartType.Cylinder)
			table.insert(pools, { at = p, r = r })
		end
	end

	-- 흙길: 도착 지점마다 숲 가장자리까지(원작: 길을 따라 한가운데로)
	local roads = {}
	local function road(points: { Vector2 })
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			local len = (b - a).Magnitude
			local dirV = (b - a).Unit
			for t = 0, len, 6 do
				local p = a + dirV * t
				local g = groundV(p)
				local c = g - Vector3.new(0, 0.5, 0)
				terrain:FillBlock(CFrame.lookAt(c, c + Vector3.new(dirV.X, 0, dirV.Y)), Vector3.new(9, 1.4, 8), MAT.BASE)
				table.insert(roads, p)
			end
		end
	end
	local edge = F.WITCH.r + 4
	road({ Floor3.ARRIVALS.N.at, Vector2.new(0, -edge) })
	road({ Floor3.ARRIVALS.E.at, Vector2.new(E.at.X - plateauR - 150, 0), Vector2.new(edge, 0) })
	road({ Floor3.ARRIVALS.S.at, Vector2.new(60, 640), Vector2.new(0, edge) })
	road({ Floor3.ARRIVALS.W.at, Vector2.new(-edge, 0) })
	local function nearRoad(p: Vector2, pad: number): boolean
		for _, q in roads do
			if (q - p).Magnitude < pad then
				return true
			end
		end
		return false
	end
	task.wait()

	---------------------------------------------------------------- 필드 장식
	-- 습지: 갈대 덤불·죽은 나무
	local reedColor = { Color3.fromRGB(110, 112, 70), Color3.fromRGB(92, 96, 58) }
	local function reedClump(p: Vector3, hgt: number, colors: { Color3 }, parent: Instance)
		local yaw = rng:NextNumber(0, math.pi)
		for k = 0, 1 do
			deco({
				Name = "Reed", Size = Vector3.new(0.25, hgt, 2.6),
				CFrame = CFrame.new(p + Vector3.new(0, hgt / 2 - 0.3, 0)) * CFrame.Angles(0, yaw + k * math.pi / 2, rng:NextNumber(-0.08, 0.08)),
				Material = Enum.Material.Fabric, Color = colors[rng:NextInteger(1, #colors)], Parent = parent,
			})
		end
	end
	for _, pool in pools do
		for _ = 1, 4 do
			local a = rng:NextNumber(0, math.pi * 2)
			local p = pool.at + Vector2.new(math.cos(a), math.sin(a)) * (pool.r + rng:NextNumber(0.5, 3))
			reedClump(groundV(p), rng:NextNumber(3, 4.5), reedColor, decoF)
		end
	end
	local function deadTree(p: Vector3, color: Color3)
		local h = rng:NextNumber(10, 18)
		deco({ Name = "DeadTrunk", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 1.6, 1.6), CanCollide = true,
			CFrame = CFrame.new(p + Vector3.new(0, h / 2 - 1, 0)) * CFrame.Angles(0, 0, math.pi / 2 + rng:NextNumber(-0.12, 0.12)),
			Material = Enum.Material.Wood, Color = color, Parent = decoF })
		for _ = 1, 2 do
			local bh = rng:NextNumber(3, 6)
			deco({ Name = "Branch", Shape = Enum.PartType.Cylinder, Size = Vector3.new(bh, 0.6, 0.6),
				CFrame = CFrame.new(p + Vector3.new(0, h * rng:NextNumber(0.55, 0.85), 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), rng:NextNumber(0.3, 0.9)) * CFrame.new(bh / 2, 0, 0),
				Material = Enum.Material.Wood, Color = color, Parent = decoF })
		end
	end
	for _ = 1, 26 do
		local p = N.at + Vector2.new(rng:NextNumber(-N.r * 0.9, N.r * 0.9), rng:NextNumber(-N.r * 0.9, N.r * 0.9))
		if (p - N.at).Magnitude < N.r and not nearRoad(p, 10) then
			deadTree(groundV(p), Color3.fromRGB(70, 66, 54))
		end
	end
	-- 강어귀: 검게 썩은 갈대·쓰러진 통나무
	for _ = 1, 120 do
		local p = S.at + Vector2.new(rng:NextNumber(-S.r, S.r), rng:NextNumber(-S.r, S.r))
		if (p - S.at).Magnitude < S.r and not nearRoad(p, 6) then
			reedClump(groundV(p), rng:NextNumber(2.5, 4), { Color3.fromRGB(46, 42, 36), Color3.fromRGB(60, 54, 44) }, decoF)
		end
	end
	for _ = 1, 14 do
		local p = S.at + Vector2.new(rng:NextNumber(-S.r * 0.9, S.r * 0.9), rng:NextNumber(-S.r * 0.9, S.r * 0.9))
		if (p - S.at).Magnitude < S.r and not nearRoad(p, 10) then
			local g = groundV(p)
			local len = rng:NextNumber(8, 16)
			deco({ Name = "Log", Shape = Enum.PartType.Cylinder, Size = Vector3.new(len, 1.8, 1.8), CanCollide = true,
				CFrame = CFrame.new(g + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0),
				Material = Enum.Material.Wood, Color = Color3.fromRGB(44, 38, 32), Parent = decoF })
		end
	end
	task.wait()

	-- 강철바위 언덕: 강철빛 바위 기둥
	for _ = 1, 26 do
		local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(20, plateauR - 20)
		local p = E.at + Vector2.new(math.cos(a), math.sin(a)) * d
		if not nearRoad(p, 14) then
			local g = groundV(p)
			local h = rng:NextNumber(8, 22)
			deco({ Name = "SteelRock", Size = Vector3.new(rng:NextNumber(3, 6), h, rng:NextNumber(3, 6)), CanCollide = true, CastShadow = true,
				CFrame = CFrame.new(g + Vector3.new(0, h / 2 - 1.5, 0)) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), rng:NextNumber(0, math.pi), rng:NextNumber(-0.15, 0.15)),
				Material = Enum.Material.Slate, Color = Color3.fromRGB(78, 84, 96), Parent = decoF })
		end
	end

	-- 조각 사원: 무너진 석조 건물 잔해, 목이 부러진 조각상(원작)
	local T = F.TEMPLE
	local stone = Color3.fromRGB(146, 142, 134)
	local templeC = groundV(T.at)
	deco({ Name = "TempleFloor", Size = Vector3.new(70, 2, 50), CanCollide = true, CFrame = CFrame.new(templeC + Vector3.new(0, 0.6, 0)),
		Material = Enum.Material.Slate, Color = stone:Lerp(Color3.new(0, 0, 0), 0.1), Parent = decoF })
	for row = -1, 1, 2 do
		for k = 0, 5 do
			local h = if rng:NextNumber() < 0.4 then rng:NextNumber(4, 10) else 22
			local p = templeC + Vector3.new(-27 + k * 10.8, 1.6, row * 18)
			if rng:NextNumber() < 0.25 then -- 쓰러진 기둥
				deco({ Name = "Column", Shape = Enum.PartType.Cylinder, Size = Vector3.new(18, 3, 3), CanCollide = true,
					CFrame = CFrame.new(p + Vector3.new(0, 1.5, row * 6)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
					Material = Enum.Material.Slate, Color = stone, Parent = decoF })
			else
				deco({ Name = "Column", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 3, 3), CanCollide = true, CastShadow = true,
					CFrame = CFrame.new(p + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
					Material = Enum.Material.Slate, Color = stone, Parent = decoF })
			end
		end
	end
	deco({ Name = "BackWall", Size = Vector3.new(30, 16, 3), CanCollide = true, CastShadow = true,
		CFrame = CFrame.new(templeC + Vector3.new(-10, 8.6, -24)) * CFrame.Angles(0, 0, 0.04), Material = Enum.Material.Slate, Color = stone, Parent = decoF })
	local function statue(g: Vector3, fallen: boolean)
		local base = CFrame.new(g) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
		local col = stone:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.08))
		deco({ Name = "Pedestal", Size = Vector3.new(3.4, 2, 3.4), CanCollide = true, CFrame = base * CFrame.new(0, 0.6, 0), Material = Enum.Material.Slate, Color = col, Parent = decoF })
		local body = if fallen then base * CFrame.new(2.5, 1.2, 0) * CFrame.Angles(0, 0, math.pi / 2) else base * CFrame.new(0, 4.3, 0)
		deco({ Name = "StatueBody", Size = Vector3.new(2.2, 5, 1.5), CanCollide = true, CastShadow = true, CFrame = body, Material = Enum.Material.Slate, Color = col, Parent = decoF })
		deco({ Name = "Shoulders", Size = Vector3.new(3, 0.8, 1.6), CFrame = body * CFrame.new(0, 2.2, 0), Material = Enum.Material.Slate, Color = col, Parent = decoF })
		deco({ Name = "NeckStump", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 0.8, 0.8), CFrame = body * CFrame.new(0, 2.85, 0) * CFrame.Angles(0, 0, math.pi / 2),
			Material = Enum.Material.Slate, Color = col:Lerp(Color3.new(0, 0, 0), 0.25), Parent = decoF })
		local headAt = g + Vector3.new(rng:NextNumber(-4, 4), 0.6, rng:NextNumber(-4, 4))
		deco({ Name = "FallenHead", Shape = Enum.PartType.Ball, Size = Vector3.new(1.4, 1.4, 1.4), CFrame = CFrame.new(headAt), Material = Enum.Material.Slate, Color = col, Parent = decoF })
	end
	for _ = 1, 22 do
		local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(30, T.r * 0.9)
		local p = T.at + Vector2.new(math.cos(a), math.sin(a)) * d
		statue(groundV(p), rng:NextNumber() < 0.3)
	end
	for _ = 1, 12 do -- 무너진 석조 건물(벽 두세 면만 남음)
		local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(50, T.r * 0.9)
		local g = groundV(T.at + Vector2.new(math.cos(a), math.sin(a)) * d)
		local base = CFrame.new(g) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
		local size = rng:NextNumber(12, 20)
		for n = 0, rng:NextInteger(1, 2) do
			local h = rng:NextNumber(3, 11)
			local cf = base * CFrame.Angles(0, n * math.pi / 2, 0) * CFrame.new(0, h / 2 - 1, -size / 2)
			deco({ Name = "Wall", Size = Vector3.new(size * rng:NextNumber(0.5, 1), h, 1.8), CanCollide = true, CastShadow = true, CFrame = cf,
				Material = Enum.Material.Slate, Color = stone, Parent = decoF })
		end
	end
	task.wait()

	-- 오크 군락지: 나무 울타리·가죽 천막·화톳불, 한가운데 제단과 석상(원작)
	local OR = F.ORC
	local orcC = groundV(OR.at)
	local gates = {}
	for _, to in { F.WITCH.at, E.at, S.at, Vector2.new(R, R) } do
		local d = to - OR.at
		table.insert(gates, math.atan2(d.Y, d.X))
	end
	local fenceR = OR.r * 0.82
	local n = math.floor(2 * math.pi * fenceR / 2.8)
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local open = false
		for _, ga in gates do
			local diff = math.abs((a - ga + math.pi) % (2 * math.pi) - math.pi)
			if diff < 0.09 then
				open = true
				break
			end
		end
		if not open then
			local p = OR.at + Vector2.new(math.cos(a), math.sin(a)) * fenceR
			local g = groundV(p)
			local h = rng:NextNumber(7, 9.5)
			deco({ Name = "Stake", Size = Vector3.new(1.5, h, 1.5), CanCollide = true,
				CFrame = CFrame.new(g + Vector3.new(0, h / 2 - 1, 0)) * CFrame.Angles(rng:NextNumber(-0.06, 0.06), a, rng:NextNumber(-0.06, 0.06)),
				Material = Enum.Material.Wood, Color = Color3.fromRGB(92, 70, 48), Parent = decoF })
		end
	end
	local hide = { Color3.fromRGB(122, 96, 70), Color3.fromRGB(104, 82, 62), Color3.fromRGB(132, 110, 82) }
	local huts = {}
	local tries = 0
	while #huts < 16 and tries < 400 do
		tries += 1
		local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(55, fenceR - 22)
		local p = OR.at + Vector2.new(math.cos(a), math.sin(a)) * d
		local ok = true
		for _, h in huts do
			if (h - p).Magnitude < 26 then
				ok = false
				break
			end
		end
		if ok then
			table.insert(huts, p)
			local g = groundV(p)
			local col = hide[rng:NextInteger(1, #hide)]
			deco({ Name = "HutWall", Shape = Enum.PartType.Cylinder, Size = Vector3.new(6, 12, 12), CanCollide = true, CastShadow = true,
				CFrame = CFrame.new(g + Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), Material = Enum.Material.Fabric, Color = col, Parent = decoF })
			for k = 0, 2 do
				local r = 13 - k * 4
				deco({ Name = "HutRoof", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.2, r, r), CastShadow = true,
					CFrame = CFrame.new(g + Vector3.new(0, 6.2 + k * 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Material = Enum.Material.Fabric, Color = col:Lerp(Color3.new(0, 0, 0), 0.15), Parent = decoF })
			end
			deco({ Name = "HutPole", Size = Vector3.new(0.5, 5, 0.5), CFrame = CFrame.new(g + Vector3.new(0, 11, 0)), Material = Enum.Material.Wood, Color = Color3.fromRGB(80, 60, 40), Parent = decoF })
		end
	end
	local function bonfire(g: Vector3)
		for k = 0, 1 do
			deco({ Name = "Firewood", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 0.8, 0.8), CFrame = CFrame.new(g + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, k * math.pi / 2, 0),
				Material = Enum.Material.Wood, Color = Color3.fromRGB(60, 44, 30), Parent = decoF })
		end
		local flame = deco({ Name = "Flame", Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2.6, 2), CFrame = CFrame.new(g + Vector3.new(0, 1.3, 0)),
			Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 140, 50), Transparency = 0.25, Parent = decoF })
		local fire = Instance.new("Fire")
		fire.Size = 6
		fire.Heat = 9
		fire.Parent = flame
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 150, 70)
		light.Range = 28
		light.Brightness = 1.6
		light.Parent = flame
	end
	for k = 0, 8 do
		local a = k / 9 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		bonfire(groundV(OR.at + Vector2.new(math.cos(a), math.sin(a)) * rng:NextNumber(40, fenceR - 30)))
	end
	-- 제단과 석상: 제단 뒤(군락지 바깥쪽)에 오크 셋이 선 석상(원작: 껍질이 벗겨지며 영웅 셋이 깨어난다)
	local toCenter = (F.WITCH.at - OR.at).Unit
	deco({ Name = "AltarRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 34, 34), CanCollide = true,
		CFrame = CFrame.new(orcC + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2), Material = Enum.Material.Slate, Color = Color3.fromRGB(58, 52, 50), Parent = decoF })
	local altarAt = orcC + Vector3.new(toCenter.X, 0, toCenter.Y) * 4
	local altar = newPart({ Name = "OrcAltar", Size = Vector3.new(7, 3.6, 3.6), CFrame = CFrame.lookAt(altarAt + Vector3.new(0, 2, 0), altarAt + Vector3.new(toCenter.X, 0, toCenter.Y) * 10 + Vector3.new(0, 2, 0)),
		Material = Enum.Material.Slate, Color = Color3.fromRGB(70, 60, 56), CanCollide = true, Parent = folder })
	deco({ Name = "AltarBlood", Size = Vector3.new(5, 0.2, 2.6), CFrame = altar.CFrame * CFrame.new(0, 1.85, 0), Material = Enum.Material.SmoothPlastic, Color = Color3.fromRGB(92, 24, 20), Parent = decoF })
	local back = -Vector3.new(toCenter.X, 0, toCenter.Y)
	local statueC = orcC + back * 8
	local statueParts = {}
	local stoneShell = Color3.fromRGB(108, 104, 98)
	local pedestal = deco({ Name = "StatuePedestal", Size = Vector3.new(22, 3, 8), CanCollide = true, CFrame = CFrame.lookAt(statueC + Vector3.new(0, 1.5, 0), statueC + Vector3.new(0, 1.5, 0) - back),
		Material = Enum.Material.Slate, Color = Color3.fromRGB(80, 76, 72), Parent = decoF })
	local heroSpots = {}
	for k = -1, 1 do
		local fcf = pedestal.CFrame * CFrame.new(k * 7, 1.5, 0)
		local function sp(name: string, size: Vector3, off: CFrame)
			local p = deco({ Name = name, Size = size, CFrame = fcf * off, CanCollide = true, CastShadow = true, Material = Enum.Material.Slate, Color = stoneShell, Parent = decoF })
			table.insert(statueParts, p)
		end
		sp("SBody", Vector3.new(4, 5, 2.6), CFrame.new(0, 5.5, 0))
		sp("SHead", Vector3.new(2.4, 2.2, 2.4), CFrame.new(0, 9.1, -0.2))
		sp("SArmL", Vector3.new(1.2, 4, 1.2), CFrame.new(-2.7, 5, -0.2))
		sp("SArmR", Vector3.new(1.2, 4, 1.2), CFrame.new(2.7, 5, -0.2))
		sp("SLegL", Vector3.new(1.4, 3, 1.6), CFrame.new(-1, 1.5, 0))
		sp("SLegR", Vector3.new(1.4, 3, 1.6), CFrame.new(1, 1.5, 0))
		sp("SWeapon", Vector3.new(0.5, 0.5, 6), CFrame.new(2.7, 3.5, -2.6))
		table.insert(heroSpots, (fcf * CFrame.new(0, 0, -7)).Position)
	end
	task.wait()

	-- 가시갈대 밭: 어깨까지 오는 가시갈대, 지형지물 없이 평평(원작)
	local RD = F.REED
	local thorn = { Color3.fromRGB(150, 138, 92), Color3.fromRGB(128, 118, 80), Color3.fromRGB(140, 124, 84) }
	local reedF = sub("ThornReeds")
	local placed = 0
	tries = 0
	while placed < 1100 and tries < 4000 do
		tries += 1
		local p = RD.at + Vector2.new(rng:NextNumber(-RD.r, RD.r), rng:NextNumber(-RD.r, RD.r))
		if (p - RD.at).Magnitude < RD.r and math.abs(p.Y) > 6 then
			reedClump(groundV(p), rng:NextNumber(4.6, 5.8), thorn, reedF)
			placed += 1
			if placed % 200 == 0 then
				task.wait()
			end
		end
	end

	-- 황혼의 비탈길: 바위·순례자 돌탑(설계)
	local WF = F.W
	for _ = 1, 36 do
		local p = WF.at + Vector2.new(rng:NextNumber(-WF.r, WF.r * 0.7), rng:NextNumber(-WF.r, WF.r))
		if not nearRoad(p, 16) then
			terrain:FillBall(groundV(p), rng:NextNumber(4, 10), MAT.W)
		end
	end
	for _ = 1, 12 do
		local p = Vector2.new(rng:NextNumber(-1000, -500), rng:NextNumber(-28, 28))
		if math.abs(p.Y) > 8 then
			local g = groundV(p)
			for k = 0, 3 do
				local s = 2.6 - k * 0.5
				deco({ Name = "Cairn", Size = Vector3.new(s, 0.9, s), CFrame = CFrame.new(g + Vector3.new(0, 0.3 + k * 0.85, 0)) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0),
					Material = Enum.Material.Slate, Color = Color3.fromRGB(96, 82, 76), Parent = decoF })
			end
		end
	end
	task.wait()

	---------------------------------------------------------------- 마녀의 숲
	local WI = F.WITCH
	-- 한가운데 빈터와 4층 포탈 돌기둥
	local center = groundV(WI.at)
	local spire = newPart({ Name = "FourthSpire", Size = Vector3.new(6, 34, 6), CFrame = CFrame.new(center + Vector3.new(0, 16, 6)),
		Material = Enum.Material.Slate, Color = Color3.fromRGB(40, 34, 48), CanCollide = true, Parent = folder })
	for k = 0, 3 do
		deco({ Name = "Rune", Size = Vector3.new(1.2, 1.2, 0.2), CFrame = spire.CFrame * CFrame.new(0, -6 + k * 5, -3.05) * CFrame.Angles(0, 0, math.pi / 4),
			Material = Enum.Material.Neon, Color = Color3.fromRGB(170, 140, 255), Parent = decoF })
	end
	-- 마녀의 오두막 자리(원작: 숲 안 무작위 자리에 생긴다) — 미리 빈터로 비워 둔다
	local hutSites = {}
	for k = 1, WITCH.hutSites do
		local a = k / WITCH.hutSites * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local d = rng:NextNumber(110, WI.r - 40)
		table.insert(hutSites, WI.at + Vector2.new(math.cos(a), math.sin(a)) * d)
	end
	local function clearOf(p: Vector2): boolean
		if (p - WI.at).Magnitude < WITCH.clearingR + 6 then
			return false
		end
		for _, h in hutSites do
			if (p - h).Magnitude < 20 then
				return false
			end
		end
		return true
	end
	-- 비틀린 나무(원작: 움직이는 나무가 있다 → 나무마다 모델로 묶어 옮길 수 있게)
	local trees = {}
	local sp = WITCH.treeSpacing
	for gx = -WI.r, WI.r, sp do
		for gz = -WI.r, WI.r, sp do
			local p = WI.at + Vector2.new(gx + rng:NextNumber(-sp * 0.4, sp * 0.4), gz + rng:NextNumber(-sp * 0.4, sp * 0.4))
			if (p - WI.at).Magnitude < WI.r - 4 and clearOf(p) and rng:NextNumber() < 0.8 then
				local g = groundV(p)
				local model = Instance.new("Model")
				model.Name = "WitchTree"
				local h = rng:NextNumber(16, 28)
				local lean = rng:NextNumber(-0.25, 0.25)
				local yaw = rng:NextNumber(0, math.pi * 2)
				local trunk = newPart({ Name = "Trunk", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 2.4, 2.4),
					CFrame = CFrame.new(g) * CFrame.Angles(0, yaw, lean) * CFrame.new(0, h / 2 - 1, 0) * CFrame.Angles(0, 0, math.pi / 2),
					Material = Enum.Material.Wood, Color = Color3.fromRGB(46, 38, 42), CanCollide = true, CanQuery = true, Parent = model })
				local top = trunk.CFrame * CFrame.new(h / 2 - 1, 0, 0)
				deco({ Name = "Crown", Shape = Enum.PartType.Ball, Size = Vector3.new(14, 10, 14), CFrame = CFrame.new(top.Position + Vector3.new(0, 2, 0)),
					Material = Enum.Material.Grass, Color = Color3.fromRGB(34, 30, 40), Parent = model })
				deco({ Name = "Vine", Size = Vector3.new(0.35, h * 0.7, 0.35), CFrame = trunk.CFrame * CFrame.Angles(0, 0, -math.pi / 2) * CFrame.new(1.25, -h * 0.1, 0) * CFrame.Angles(0, 0, 0.18),
					Material = Enum.Material.Grass, Color = Color3.fromRGB(46, 70, 40), Parent = model })
				model.PrimaryPart = trunk
				model.Parent = treesF
				table.insert(trees, model)
			end
		end
		if #trees % 120 == 0 then
			task.wait()
		end
	end
	-- 메마른 가시덤불에 덩굴이 뱀처럼 감겼다(원작)
	for _ = 1, 170 do
		local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(WITCH.clearingR + 8, WI.r - 6)
		local p = WI.at + Vector2.new(math.cos(a), math.sin(a)) * d
		if clearOf(p) then
			local g = groundV(p)
			local r = rng:NextNumber(2.5, 4.5)
			deco({ Name = "ThornBush", Shape = Enum.PartType.Ball, Size = Vector3.new(r * 2, r * 1.4, r * 2), CFrame = CFrame.new(g + Vector3.new(0, r * 0.4, 0)),
				Material = Enum.Material.Wood, Color = Color3.fromRGB(58, 48, 44), Transparency = 0.15, Parent = decoF })
			deco({ Name = "Vine", Shape = Enum.PartType.Cylinder, Size = Vector3.new(r * 2.4, 0.3, 0.3),
				CFrame = CFrame.new(g + Vector3.new(0, r * 0.6, 0)) * CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, math.pi), rng:NextNumber(-0.4, 0.4)),
				Material = Enum.Material.Grass, Color = Color3.fromRGB(52, 76, 44), Parent = decoF })
		end
	end
	task.wait()

	---------------------------------------------------------------- 도착 지점
	local arrivals = {}
	for dir, a in Floor3.ARRIVALS do
		local g = groundV(a.at)
		local face = Vector3.new(a.face.X, 0, a.face.Y)
		arrivals[dir] = {
			pos = g,
			face = face,
			-- 돌아가는 포탈 구슬이 화면을 가리지 않게 포탈 뒤에 서서 맵 안쪽을 본다
			start = CFrame.lookAt(g - face * 9 + Vector3.new(0, 3.5, 0), g + face * 20 + Vector3.new(0, 3.5, 0)),
		}
	end

	---------------------------------------------------------------- 몬스터 자리
	local spots = {}
	for field, sp3 in Floor3.SPAWNS do
		local f = F[field]
		local list = {}
		local t = 0
		while #list < sp3.spots and t < 1500 do
			t += 1
			local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0, f.r * 0.92)
			local v = f.at + Vector2.new(math.cos(a), math.sin(a)) * d
			local g = groundV(v)
			local ok = Floor3.fieldAt(g) == field
			if ok then
				for _, arr in arrivals do
					if (v2(arr.pos) - v).Magnitude < 80 then
						ok = false
					end
				end
			end
			if ok and field == "E" and g.Y < O.Y + hE - 4 then -- 강철바위 언덕 무리는 고지대 위에만
				ok = false
			end
			if ok and field == "ORC" and (v - OR.at).Magnitude < 34 then -- 제단 둘레는 비운다
				ok = false
			end
			if ok and field == "WITCH" and not clearOf(v) then
				ok = false
			end
			if ok then
				for _, s in list do
					if (v2(s) - v).Magnitude < (if field == "ORC" then 30 else 42) then
						ok = false
						break
					end
				end
			end
			if ok then
				table.insert(list, g)
			end
		end
		spots[field] = list
	end

	local hutWorld = {}
	for _, h in hutSites do
		table.insert(hutWorld, groundV(h))
	end
	folder.Parent = Workspace
	return {
		folder = folder,
		arrivals = arrivals,
		spots = spots,
		portalPos = center + Vector3.new(0, 5, -4),
		spire = spire,
		hutSites = hutWorld,
		trees = trees,
		altar = { part = altar, statue = statueParts, heroSpots = heroSpots },
		groundAt = groundAt,
		rng = rng,
	}
end

return Floor3Generator
