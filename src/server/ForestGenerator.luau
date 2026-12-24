-- 2층 고블린 숲 생성기 (원작 근거는 Config/Floor2.luau 머리말)
-- 길 없는 숲: 낙엽 덮인 땅(지형) + 단단한 나무(파트) + 덤불. 가운데 도착 빈터, 바깥은 바위벽.
-- 판마다 새 시드: 나무·덤불·고블린 굴·외곽 비석 자리·진짜 비석이 바뀐다.
-- 돌려주는 forest: start(CFrame), arrival(Vector3), steles({part}), holes({pos}), hobSpots({pos}), real, groundAt, rng, folder
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor2 = require(ReplicatedStorage.Shared.Config.Floor2)

local ForestGenerator = {}
local terrain = Workspace.Terrain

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

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- 포탈 비석(1층과 같은 모양)
local function buildStele(cf: CFrame, parent: Instance, index: number): BasePart
	local stele = newPart({
		Name = "PortalStele_" .. index,
		Size = Vector3.new(4, 10, 1.4),
		CFrame = cf * CFrame.new(0, 5, 0),
		Material = Enum.Material.Slate,
		Color = Color3.fromRGB(70, 74, 82),
		CanCollide = true,
		CanQuery = true,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Runes"
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.Brightness = 1
	gui.PixelsPerStud = 30
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	for n = 0, 2 do
		local rune = Instance.new("Frame")
		rune.AnchorPoint = Vector2.new(0.5, 0.5)
		rune.Position = UDim2.fromScale(0.5, 0.25 + n * 0.25)
		rune.Size = UDim2.fromOffset(34, 34)
		rune.Rotation = 45
		rune.BackgroundTransparency = 1
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(190, 220, 170)
		stroke.Thickness = 4
		stroke.Transparency = 0.4
		stroke.Parent = rune
		rune.Parent = gui
	end
	gui.Parent = stele
	stele.Parent = parent
	return stele
end

-- 단단한 나무(원작: 망치로 쳐도 껍질만 벗겨짐) — 줄기 + 잎 덩어리
local function buildTree(rng: Random, pos: Vector3, parent: Instance)
	local h = rng:NextNumber(18, 32)
	local d = rng:NextNumber(2.2, 3.8)
	local shade = rng:NextNumber(0.85, 1.1)
	newPart({
		Name = "Trunk",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(h, d, d),
		CFrame = CFrame.new(pos + Vector3.new(0, h / 2 - 1, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Material = Enum.Material.Wood,
		Color = Color3.fromRGB(math.floor(78 * shade), math.floor(58 * shade), math.floor(42 * shade)),
		CanCollide = true,
		CanQuery = true,
		Parent = parent,
	})
	local leaf = Color3.fromRGB(math.floor(40 * shade), math.floor(70 * shade), math.floor(46 * shade))
	for k = 1, 2 do
		local r = rng:NextNumber(7, 11) * (if k == 1 then 1 else 0.75)
		local off = Vector3.new(rng:NextNumber(-2.5, 2.5), h - 2 + (k - 1) * r * 0.6, rng:NextNumber(-2.5, 2.5))
		newPart({
			Name = "Leaves",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(r * 2, r * 2, r * 2),
			CFrame = CFrame.new(pos + off),
			Material = Enum.Material.Grass,
			Color = leaf,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Parent = parent,
		})
	end
end

local function buildBush(rng: Random, pos: Vector3, parent: Instance)
	local r = rng:NextNumber(1.8, 3.4)
	local shade = rng:NextNumber(0.8, 1.05)
	newPart({
		Name = "Bush",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(r * 2.4, r * 1.5, r * 2.4),
		CFrame = CFrame.new(pos + Vector3.new(0, r * 0.35, 0)),
		Material = Enum.Material.Grass,
		Color = Color3.fromRGB(math.floor(46 * shade), math.floor(66 * shade), math.floor(40 * shade)),
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Parent = parent,
	})
end

-- 고블린 굴(원작: 숲 곳곳의 토끼굴 같은 구멍에서 고블린이 기어나온다)
local function buildHole(pos: Vector3, parent: Instance)
	local hole = newPart({
		Name = "GoblinHole",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, 3.6, 3.6),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Material = Enum.Material.SmoothPlastic,
		Color = Color3.fromRGB(8, 6, 6),
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = parent,
	})
	newPart({
		Name = "Mound",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, 5.6, 5.6),
		CFrame = CFrame.new(pos + Vector3.new(0, -0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Material = Enum.Material.Ground,
		Color = Color3.fromRGB(70, 56, 42),
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = parent,
	})
	return hole
end

function ForestGenerator.generate(dir: string, seed: number)
	local R = Floor2.REGIONS[dir]
	local O = R.origin
	local W, L = R.width, R.length
	local rng = Random.new(seed)

	local old = Workspace:FindFirstChild("Floor2_" .. dir)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Floor2_" .. dir
	local trees = Instance.new("Folder")
	trees.Name = "Trees"
	trees.Parent = folder

	local function edgeDist(p: Vector3): number
		return math.min(W / 2 - math.abs(p.X - O.X), L / 2 - math.abs(p.Z - O.Z))
	end

	---------------------------------------------------------------- 땅(낙엽)·벽
	-- 낙엽 덮인 땅: 1층이 LeafyGrass 색을 따로 쓰므로 숲은 Ground 를 낙엽색으로 쓴다
	terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(74, 70, 46))
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, 50, 0)), Vector3.new(W + 160, 110, L + 160), Enum.Material.Air)
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, -6, 0)), Vector3.new(W + 160, 12, L + 160), Enum.Material.Ground)
	local wallH = 80
	for _, side in {
		{ Vector3.new(0, 0, -(L / 2 + 25)), Vector3.new(W + 160, wallH, 50) },
		{ Vector3.new(0, 0, L / 2 + 25), Vector3.new(W + 160, wallH, 50) },
		{ Vector3.new(-(W / 2 + 25), 0, 0), Vector3.new(50, wallH, L + 160) },
		{ Vector3.new(W / 2 + 25, 0, 0), Vector3.new(50, wallH, L + 160) },
	} do
		terrain:FillBlock(CFrame.new(O + side[1] + Vector3.new(0, wallH / 2 - 6, 0)), side[2], Enum.Material.Rock)
	end

	---------------------------------------------------------------- 자리 잡기: 도착 빈터 / 외곽 비석 / 고블린 굴 / 홉고블린
	local arrival = O
	local open = { { pos = arrival, r = R.arrivalRadius } } -- 나무를 세우지 않는 동그란 자리들

	-- 포탈 비석 8개: 최외곽부를 따라 고르게(원작: 후발 팀은 최외곽부를 크게 돌며 찾는다)
	local inset = R.outskirts * 0.4
	local w2, l2 = W - inset * 2, L - inset * 2
	local perim = (w2 + l2) * 2
	local phase = rng:NextNumber(0, perim)
	local function onRing(t: number): Vector3
		t %= perim
		local x0, z0 = O.X - w2 / 2, O.Z - l2 / 2
		if t < w2 then
			return Vector3.new(x0 + t, O.Y, z0)
		end
		t -= w2
		if t < l2 then
			return Vector3.new(x0 + w2, O.Y, z0 + t)
		end
		t -= l2
		if t < w2 then
			return Vector3.new(x0 + w2 - t, O.Y, z0 + l2)
		end
		t -= w2
		return Vector3.new(x0, O.Y, z0 + l2 - t)
	end
	local stelePos = {}
	for i = 1, R.steles do
		local t = phase + (i - 1 + rng:NextNumber(-0.25, 0.25)) * perim / R.steles
		local p = onRing(t)
		table.insert(stelePos, p)
		table.insert(open, { pos = p, r = 10 })
	end

	-- 고블린 굴: 도착 지점에서 떨어진 안쪽 숲, 서로 멀리
	local holes = {}
	local tries = 0
	while #holes < R.holes and tries < 3000 do
		tries += 1
		local p = O + Vector3.new(rng:NextNumber(-W / 2, W / 2), 0, rng:NextNumber(-L / 2, L / 2))
		local ok = edgeDist(p) > R.outskirts and flat(p, arrival) > R.holeMinDist
		if ok then
			for _, h in holes do
				if flat(h, p) < 75 then
					ok = false
					break
				end
			end
		end
		if ok then
			table.insert(holes, p)
			table.insert(open, { pos = p, r = 14 })
		end
	end

	-- 홉고블린 자리: 외곽부(비석과 겹치지 않게)
	local hobSpots = {}
	tries = 0
	while #hobSpots < R.hobSpots and tries < 3000 do
		tries += 1
		local p = O + Vector3.new(rng:NextNumber(-W / 2 + 20, W / 2 - 20), 0, rng:NextNumber(-L / 2 + 20, L / 2 - 20))
		local ok = edgeDist(p) < R.outskirts * 0.8
		if ok then
			for _, q in hobSpots do
				if flat(q, p) < 90 then
					ok = false
					break
				end
			end
			for _, q in stelePos do
				if flat(q, p) < 30 then
					ok = false
					break
				end
			end
		end
		if ok then
			table.insert(hobSpots, p)
			table.insert(open, { pos = p, r = 8 })
		end
	end

	local function inOpen(p: Vector3, pad: number): boolean
		for _, n in open do
			if flat(n.pos, p) < n.r + pad then
				return true
			end
		end
		return false
	end

	---------------------------------------------------------------- 낮은 둔덕(빈 자리는 피해서)
	for _ = 1, 50 do
		local p = O + Vector3.new(rng:NextNumber(-W / 2, W / 2), 0, rng:NextNumber(-L / 2, L / 2))
		local r = rng:NextNumber(10, 20)
		if not inOpen(p, r) then
			terrain:FillBall(p + Vector3.new(0, -r * 0.78, 0), r, Enum.Material.Ground)
		end
	end

	task.wait() -- 지형을 채운 바로 그 순간에는 땅을 못 짚는다: 서버가 켜질 때 귀환 포탈이 땅속 14 밑에 서 있었음(12-24)
	local groundParams = RaycastParams.new()
	groundParams.FilterType = Enum.RaycastFilterType.Include
	groundParams.FilterDescendantsInstances = { terrain }
	local function groundAt(p: Vector3): Vector3
		local hit = Workspace:Raycast(Vector3.new(p.X, O.Y + 40, p.Z), Vector3.new(0, -80, 0), groundParams)
		return if hit then hit.Position else Vector3.new(p.X, O.Y, p.Z)
	end

	---------------------------------------------------------------- 나무·덤불
	local sp = R.treeSpacing
	for x = -W / 2 - 20, W / 2 + 20, sp do
		for z = -L / 2 - 20, L / 2 + 20, sp do
			local p = O + Vector3.new(x + rng:NextNumber(-sp * 0.4, sp * 0.4), 0, z + rng:NextNumber(-sp * 0.4, sp * 0.4))
			local chance = if edgeDist(p) < 14 then 0.95 else R.treeChance
			if rng:NextNumber() < chance and not inOpen(p, 4) then
				buildTree(rng, groundAt(p), trees)
			end
		end
	end
	for _ = 1, R.bushes do
		local p = O + Vector3.new(rng:NextNumber(-W / 2, W / 2), 0, rng:NextNumber(-L / 2, L / 2))
		if not inOpen(p, 2) then
			buildBush(rng, groundAt(p), trees)
		end
	end

	---------------------------------------------------------------- 비석·굴 세우기
	local steles = {}
	for i, p in stelePos do
		local g = groundAt(p)
		local face = CFrame.lookAt(g, Vector3.new(O.X, g.Y, O.Z)) -- 숲 안쪽을 본다
		table.insert(steles, { part = buildStele(face, folder, i) })
	end
	local holeList = {}
	for _, p in holes do
		local g = groundAt(p)
		buildHole(g, folder)
		table.insert(holeList, { pos = g })
	end
	local hobList = {}
	for _, p in hobSpots do
		table.insert(hobList, { pos = groundAt(p) })
	end

	folder.Parent = Workspace
	local g = groundAt(arrival)
	return {
		dir = dir,
		folder = folder,
		arrival = g,
		start = CFrame.lookAt(g + Vector3.new(0, 3.5, 8), g + Vector3.new(0, 3.5, -10)), -- 돌아가는 포탈 바로 앞
		steles = steles,
		holes = holeList,
		hobSpots = hobList,
		real = rng:NextInteger(1, math.max(1, #steles)),
		groundAt = groundAt,
		edgeDist = edgeDist,
		inOpen = inOpen,
		rng = rng,
	}
end

return ForestGenerator
