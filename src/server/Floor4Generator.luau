-- 4층 천공의 탑 생성기: 석실(단계 하나) · 지혜의 미로 · 밀실 · 모래시계 · 상자 · 5층 포탈 비석
-- 석실(원작): 벽면마다 굳게 닫힌 문, 문마다 새긴 문양. 남쪽 문은 올라온 쪽(닫힌 채), 북·동·서 문 뒤로 위로 가는 계단
-- 모양·크기·횃불·문양 도형은 설계
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Floor4 = require(ReplicatedStorage.Shared.Config.Floor4)
local GridMaze = require(script.Parent.GridMaze)

local Gen = {}

local STONE = Color3.fromRGB(86, 88, 96)
local STONE_DARK = Color3.fromRGB(58, 60, 68)
local STONE_FLOOR = Color3.fromRGB(74, 76, 84)
local IRON = Color3.fromRGB(52, 50, 48)

local function rootFolder(): Folder
	local f = Workspace:FindFirstChild("Floor4")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Floor4"
		f.Parent = Workspace
	end
	return f :: Folder
end
Gen.rootFolder = rootFolder

local function part(parent: Instance, props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Slate
	p.Color = STONE
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end
Gen.part = part

-- 횃불: 받침 + 불꽃 + 빛
local function torch(parent: Instance, cf: CFrame, range: number?)
	part(parent, { Name = "TorchBracket", Size = Vector3.new(0.5, 1.6, 0.5), CFrame = cf, Color = IRON, Material = Enum.Material.Metal, CanCollide = false })
	local flame = part(parent, {
		Name = "TorchFlame", Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), CFrame = cf * CFrame.new(0, 1.1, 0),
		Color = Color3.fromRGB(255, 160, 70), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false,
	})
	local fire = Instance.new("Fire")
	fire.Size = 2.2
	fire.Heat = 4
	fire.Color = Color3.fromRGB(255, 140, 60)
	fire.SecondaryColor = Color3.fromRGB(255, 220, 120)
	fire.Parent = flame
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 170, 100)
	l.Range = range or 26
	l.Brightness = 1.4
	l.Shadows = false -- 그림자 지는 빛은 비싸다(라르카즈의 미로만 횃불 20개 넘음)
	l.Parent = flame
	return flame
end
Gen.torch = torch

---------------------------------------------------------------- 문양(석판에 새긴 도형, 빛나는 홈)
-- 석판 좌표(가로 u, 세로 v)의 막대 목록: { u, v, 너비, 높이, 기울기(도) }
local EMBLEMS = {
	COURAGE = { -- 칼
		{ 0, 0.8, 0.55, 4.2, 0 }, { 0, 3.1, 0.45, 0.45, 45 }, { 0, -1.5, 3.2, 0.5, 0 }, { 0, -2.3, 0.5, 1.2, 0 }, { 0, -3.05, 0.9, 0.45, 0 },
	},
	WISDOM = { -- 눈
		{ -1.35, 0.55, 3.0, 0.38, -22 }, { 1.35, 0.55, 3.0, 0.38, 22 }, { -1.35, -0.55, 3.0, 0.38, 22 }, { 1.35, -0.55, 3.0, 0.38, -22 },
		{ 0, 0, 1.1, 1.1, 45 },
	},
	ENDURANCE = { -- 모래시계
		{ 0, 2.7, 4.0, 0.45, 0 }, { 0, -2.7, 4.0, 0.45, 0 }, { 0, 0, 0.42, 6.0, 33 }, { 0, 0, 0.42, 6.0, -33 },
	},
	FATE = { -- 바퀴(여섯 살)
		{ 0, 0, 0.42, 5.4, 0 }, { 0, 0, 0.42, 5.4, 60 }, { 0, 0, 0.42, 5.4, -60 }, { 0, 0, 1.3, 1.3, 45 },
	},
}

local function drawEmblem(door, kind: string?)
	if door.emblem then
		door.emblem:Destroy()
		door.emblem = nil
	end
	if not kind then
		return
	end
	local info = Floor4.DOORS[kind]
	local m = Instance.new("Model")
	m.Name = "Emblem"
	for _, b in EMBLEMS[kind] do
		part(m, {
			Name = "Groove", Size = Vector3.new(b[3], b[4], 0.25), CanCollide = false, CanQuery = false,
			CFrame = door.plaqueCF * CFrame.new(b[1], b[2], -0.32) * CFrame.Angles(0, 0, math.rad(b[5])),
			Color = info.color, Material = Enum.Material.Neon, Transparency = 0.2,
		})
	end
	local glow = Instance.new("PointLight")
	glow.Color = info.color
	glow.Range = 14
	glow.Brightness = 0.9
	glow.Parent = m:FindFirstChild("Groove")
	m.Parent = door.folder
	door.emblem = m
end
Gen.drawEmblem = drawEmblem

---------------------------------------------------------------- 석실
-- 옆면 기준: o = 바깥쪽, r = 벽을 따라가는 방향
local SIDES = {
	N = { o = Vector3.new(0, 0, -1), r = Vector3.new(1, 0, 0) },
	S = { o = Vector3.new(0, 0, 1), r = Vector3.new(-1, 0, 0) },
	E = { o = Vector3.new(1, 0, 0), r = Vector3.new(0, 0, 1) },
	W = { o = Vector3.new(-1, 0, 0), r = Vector3.new(0, 0, -1) },
}
Gen.SIDES = SIDES

local function sideCF(base: Vector3, side, u: number, v: number, w: number): CFrame
	local half = Floor4.ROOM / 2
	local pos = base + side.o * (half + w) + side.r * u + Vector3.new(0, v, 0)
	return CFrame.fromMatrix(pos, side.r, Vector3.yAxis)
end

-- 벽 한 면(가운데 문 구멍) + 문짝 + 문양 석판 (+ 바깥쪽 계단)
local function buildWall(room, key: string, withStair: boolean)
	local side = SIDES[key]
	local base = room.base
	local R, H, DW, DH = Floor4.ROOM, Floor4.WALL_H, Floor4.DOOR_W, Floor4.DOOR_H
	local T = 3
	local folder = Instance.new("Folder")
	folder.Name = "Wall_" .. key
	folder.Parent = room.model
	local segLen = (R - DW) / 2 + T
	for _, sgn in { -1, 1 } do
		part(folder, { Name = "Wall", Size = Vector3.new(segLen, H, T), CFrame = sideCF(base, side, sgn * (DW / 2 + segLen / 2), H / 2, T / 2), Color = STONE })
	end
	part(folder, { Name = "Lintel", Size = Vector3.new(DW, H - DH, T), CFrame = sideCF(base, side, 0, DH + (H - DH) / 2, T / 2), Color = STONE })
	-- 문틀(어두운 돌)
	for _, sgn in { -1, 1 } do
		part(folder, { Name = "Jamb", Size = Vector3.new(1.2, DH + 1, T + 0.8), CFrame = sideCF(base, side, sgn * (DW / 2 + 0.3), (DH + 1) / 2, T / 2), Color = STONE_DARK })
	end
	part(folder, { Name = "Head", Size = Vector3.new(DW + 2.4, 1.2, T + 0.8), CFrame = sideCF(base, side, 0, DH + 0.6, T / 2), Color = STONE_DARK })
	-- 문짝: 두꺼운 돌판에 쇠띠
	local closedCF = sideCF(base, side, 0, DH / 2, T / 2)
	local slab = part(folder, { Name = "DoorSlab", Size = Vector3.new(DW, DH, 1.6), CFrame = closedCF, Color = Color3.fromRGB(66, 64, 66) })
	local bands = {}
	for _, v in { -DH * 0.3, DH * 0.3 } do
		table.insert(bands, part(folder, {
			Name = "DoorBand", Size = Vector3.new(DW, 0.6, 1.8), CFrame = closedCF * CFrame.new(0, v, 0), Color = IRON, Material = Enum.Material.Metal, CanCollide = false,
		}))
	end
	-- 문양 석판(문 위, 안쪽 면)
	local plaqueCF = sideCF(base, side, 0, DH + 4.6, -0.2) * CFrame.Angles(0, math.pi, 0)
	part(folder, { Name = "Plaque", Size = Vector3.new(7.4, 7.4, 0.5), CFrame = plaqueCF, Color = STONE_DARK, CanCollide = false })
	local door = {
		key = key, side = side, folder = folder, slab = slab, bands = bands, closedCF = closedCF, plaqueCF = plaqueCF,
		open = false, kind = nil, emblem = nil, prompt = nil :: ProximityPrompt?,
	}
	if withStair then
		-- 문 뒤 계단: 위로 오르는 좁은 통로, 끝은 어둠
		local depth = 16
		for i = 0, 6 do
			part(folder, {
				Name = "Step", Size = Vector3.new(DW, 0.8 + i * 0.8, 2.2),
				CFrame = sideCF(base, side, 0, (0.8 + i * 0.8) / 2, T + 1.1 + i * 2.2), Color = STONE_DARK,
			})
		end
		for _, sgn in { -1, 1 } do
			part(folder, { Name = "StairWall", Size = Vector3.new(2, H, depth + 2), CFrame = sideCF(base, side, sgn * (DW / 2 + 1), H / 2, T + depth / 2), Color = STONE })
		end
		part(folder, { Name = "StairCeil", Size = Vector3.new(DW + 4, 2, depth + 2), CFrame = sideCF(base, side, 0, H + 1, T + depth / 2), Color = STONE_DARK })
		part(folder, {
			Name = "StairDark", Size = Vector3.new(DW, H, 0.5), CFrame = sideCF(base, side, 0, H / 2, T + depth + 0.5),
			Color = Color3.fromRGB(4, 4, 6), Material = Enum.Material.SmoothPlastic, CanCollide = true,
		})
		local trig = part(folder, {
			Name = "StairTrigger", Size = Vector3.new(DW - 2, 1, 3), CFrame = sideCF(base, side, 0, 1.2, T + 2),
			Transparency = 1, CanCollide = false, CanQuery = false,
		})
		local pr = Instance.new("ProximityPrompt")
		pr.Name = "ClimbPrompt"
		pr.ActionText = "오르기"
		pr.ObjectText = ""
		pr.HoldDuration = 0.5
		pr.MaxActivationDistance = 12
		pr.RequiresLineOfSight = false
		pr.Enabled = false
		pr.Parent = trig
		door.prompt = pr
		door.trigger = trig
	end
	return door
end

-- 단계 하나의 석실. base = 바닥 윗면 가운데
function Gen.room(slot: number, stage: number, name: string?)
	local o = Floor4.slotOrigin(slot)
	local base = Vector3.new(o.X, Floor4.stageY(stage), o.Z)
	local R, H = Floor4.ROOM, Floor4.WALL_H
	local model = Instance.new("Model")
	model.Name = name or string.format("Stage%d", stage)
	local room = { model = model, base = base, stage = stage, doors = {} :: { [string]: any } }
	-- 바닥: 판석 + 가운데 새긴 원
	part(model, { Name = "Floor", Size = Vector3.new(R + 8, 2, R + 8), CFrame = CFrame.new(base - Vector3.new(0, 1, 0)), Color = STONE_FLOOR })
	for _, k in { -1, 1 } do
		part(model, { Name = "Seam", Size = Vector3.new(R, 0.06, 0.4), CFrame = CFrame.new(base + Vector3.new(0, 0.02, k * R / 4)), Color = STONE_DARK, CanCollide = false })
		part(model, { Name = "Seam", Size = Vector3.new(0.4, 0.06, R), CFrame = CFrame.new(base + Vector3.new(k * R / 4, 0.02, 0)), Color = STONE_DARK, CanCollide = false })
	end
	part(model, {
		Name = "Circle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 20, 20),
		CFrame = CFrame.new(base + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = STONE_DARK, CanCollide = false,
	})
	part(model, {
		Name = "CircleIn", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 16, 16),
		CFrame = CFrame.new(base + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = STONE_FLOOR, CanCollide = false,
	})
	part(model, { Name = "Ceiling", Size = Vector3.new(R + 8, 2, R + 8), CFrame = CFrame.new(base + Vector3.new(0, H + 1, 0)), Color = STONE_DARK })
	-- 네 귀퉁이 기둥
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			part(model, { Name = "Pillar", Size = Vector3.new(4, H, 4), CFrame = CFrame.new(base + Vector3.new(sx * (R / 2 - 2), H / 2, sz * (R / 2 - 2))), Color = STONE_DARK })
		end
	end
	for key in SIDES do
		local door = buildWall(room, key, key ~= "S")
		room.doors[key] = door
		-- 문 양옆 횃불
		for _, sgn in { -1, 1 } do
			torch(model, sideCF(base, SIDES[key], sgn * 17, 9, -0.9))
		end
	end
	room.doors.S = room.doors.S -- 올라온 쪽(늘 닫힘)
	room.arrive = CFrame.lookAt(base + Vector3.new(0, 3, R / 2 - 8), base + Vector3.new(0, 3, 0))
	room.center = base
	-- 몬스터가 쏟아지는 자리: 남쪽(올라온 쪽) 빼고 벽을 따라
	room.spawnRing = {}
	for i = 0, 15 do
		local a = math.rad(-150 + i * 20)
		local p = base + Vector3.new(math.sin(a), 0, -math.cos(a)) * (R / 2 - 7)
		table.insert(room.spawnRing, p + Vector3.new(0, 3, 0))
	end
	model.Parent = rootFolder()
	return room
end

function Gen.setDoor(door, kind: string?)
	door.kind = kind
	drawEmblem(door, kind)
	if door.prompt then
		door.prompt.ObjectText = if kind then Floor4.DOORS[kind].name else ""
	end
end

function Gen.openDoor(door)
	if door.open then
		return
	end
	door.open = true
	local down = Vector3.new(0, -Floor4.DOOR_H - 0.5, 0)
	local info = TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(door.slab, info, { CFrame = door.closedCF + down }):Play()
	for _, b in door.bands do
		TweenService:Create(b, info, { CFrame = b.CFrame + down }):Play()
	end
	task.delay(1.4, function()
		if door.slab.Parent then
			door.slab.CanCollide = false
		end
		if door.prompt then
			door.prompt.Enabled = true
		end
	end)
end

function Gen.lockDoors(room)
	for _, door in room.doors do
		if door.prompt then
			door.prompt.Enabled = false
		end
	end
end

---------------------------------------------------------------- 모래시계(인내: 30초)
function Gen.hourglass(parent: Instance, at: Vector3)
	local m = Instance.new("Model")
	m.Name = "Hourglass"
	local wood = Color3.fromRGB(86, 62, 42)
	for _, y in { 0.3, 7.7 } do
		part(m, { Name = "Cap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 5, 5), CFrame = CFrame.new(at + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = wood, Material = Enum.Material.Wood })
	end
	for k = 0, 2 do
		local a = k / 3 * math.pi * 2
		part(m, { Name = "Rod", Size = Vector3.new(0.35, 7.4, 0.35), CFrame = CFrame.new(at + Vector3.new(math.cos(a) * 2.1, 4, math.sin(a) * 2.1)), Color = wood, Material = Enum.Material.Wood })
	end
	for _, y in { 2.3, 5.7 } do
		part(m, { Name = "Glass", Shape = Enum.PartType.Ball, Size = Vector3.new(3.4, 3.6, 3.4), CFrame = CFrame.new(at + Vector3.new(0, y, 0)), Color = Color3.fromRGB(200, 220, 230), Material = Enum.Material.Glass, Transparency = 0.6, CanCollide = false })
	end
	local sandColor = Color3.fromRGB(226, 196, 132)
	local top = part(m, { Name = "SandTop", Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 2.6, 2.6), CFrame = CFrame.new(at + Vector3.new(0, 5.6, 0)), Color = sandColor, Material = Enum.Material.Sand, CanCollide = false })
	local bottom = part(m, { Name = "SandBottom", Shape = Enum.PartType.Ball, Size = Vector3.new(0.4, 0.4, 0.4), CFrame = CFrame.new(at + Vector3.new(0, 1.1, 0)), Color = sandColor, Material = Enum.Material.Sand, CanCollide = false })
	part(m, { Name = "Stream", Size = Vector3.new(0.12, 3.0, 0.12), CFrame = CFrame.new(at + Vector3.new(0, 3.9, 0)), Color = sandColor, Material = Enum.Material.Neon, CanCollide = false })
	m.Parent = parent
	local function set(f: number) -- 0 → 1: 위 모래가 줄고 아래가 찬다
		local ts = math.max(0.2, 2.6 * (1 - f))
		local bs = math.max(0.4, 2.6 * f)
		top.Size = Vector3.new(ts, ts, ts)
		top.CFrame = CFrame.new(at + Vector3.new(0, 4.4 + ts / 2, 0))
		bottom.Size = Vector3.new(bs, bs, bs)
		bottom.CFrame = CFrame.new(at + Vector3.new(0, 0.6 + bs / 2, 0))
	end
	set(0)
	return m, set
end

---------------------------------------------------------------- 상자(인내의 보상)
function Gen.chest(parent: Instance, at: Vector3, title: string)
	local m = Instance.new("Model")
	m.Name = "TrialChest"
	local wood = Color3.fromRGB(96, 66, 40)
	local body = part(m, { Name = "Body", Size = Vector3.new(4, 2.2, 2.6), CFrame = CFrame.new(at + Vector3.new(0, 1.1, 0)), Color = wood, Material = Enum.Material.Wood })
	part(m, { Name = "Lid", Size = Vector3.new(4.1, 1.0, 2.7), CFrame = CFrame.new(at + Vector3.new(0, 2.7, 0)), Color = wood:Lerp(Color3.new(0, 0, 0), 0.15), Material = Enum.Material.Wood })
	for _, x in { -1.5, 1.5 } do
		part(m, { Name = "Band", Size = Vector3.new(0.35, 3.3, 2.8), CFrame = CFrame.new(at + Vector3.new(x, 1.65, 0)), Color = Color3.fromRGB(150, 126, 70), Material = Enum.Material.Metal, CanCollide = false })
	end
	local glow = part(m, { Name = "Glow", Size = Vector3.new(3.6, 0.1, 2.2), CFrame = CFrame.new(at + Vector3.new(0, 2.25, -0.1)), Color = Color3.fromRGB(255, 220, 140), Material = Enum.Material.Neon, CanCollide = false })
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 210, 130)
	l.Range = 14
	l.Brightness = 1.2
	l.Parent = glow
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "열기"
	pr.ObjectText = title
	pr.HoldDuration = 0.8
	pr.MaxActivationDistance = 9
	pr.RequiresLineOfSight = false
	pr.Parent = body
	m.Parent = parent
	return m, pr
end

---------------------------------------------------------------- 5층 포탈 비석(원작: 중심부)
function Gen.stele(parent: Instance, at: Vector3)
	local m = Instance.new("Model")
	m.Name = "FifthStele"
	part(m, { Name = "Base", Size = Vector3.new(8, 1.2, 8), CFrame = CFrame.new(at + Vector3.new(0, 0.6, 0)), Color = STONE_DARK })
	local slab = part(m, { Name = "Stele", Size = Vector3.new(4.5, 11, 1.6), CFrame = CFrame.new(at + Vector3.new(0, 6.7, 0)), Color = Color3.fromRGB(54, 52, 60) })
	local rune = part(m, { Name = "Rune", Size = Vector3.new(2.6, 7, 0.2), CFrame = CFrame.new(at + Vector3.new(0, 6.7, -0.85)), Color = Color3.fromRGB(255, 140, 80), Material = Enum.Material.Neon, Transparency = 0.7, CanCollide = false })
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 150, 90)
	l.Range = 24
	l.Brightness = 0
	l.Parent = rune
	m.Parent = parent
	return m, slab, rune, l
end

---------------------------------------------------------------- 지혜의 미로(원작: 길이 복잡하고 함정·간간이 몬스터)
-- 석실과 같은 높이, 탑 자리에서 +Z 쪽. 입구(남쪽 가운데) → 출구(북쪽 가운데)
function Gen.maze(slot: number, y: number, rng: Random)
	local W = Floor4.WISDOM
	local cols, rows, cell = W.cols, W.rows, W.cell
	local o = Floor4.slotOrigin(slot)
	local center = Vector3.new(o.X, y, o.Z + 230)
	local width, length = cols * cell, rows * cell
	local model = Instance.new("Model")
	model.Name = "WisdomMaze"
	part(model, { Name = "Floor", Size = Vector3.new(width + 6, 2, length + 6), CFrame = CFrame.new(center - Vector3.new(0, 1, 0)), Color = STONE_FLOOR })
	part(model, { Name = "Ceiling", Size = Vector3.new(width + 6, 2, length + 6), CFrame = CFrame.new(center + Vector3.new(0, W.wallH + 1, 0)), Color = STONE_DARK })
	local grid = GridMaze.new(cols, rows, cell, center)
	local entryC, exitC = math.ceil(cols / 2), math.ceil(cols / 2)
	grid:carve(rng, entryC, rows, 0.08)
	grid.h[entryC][rows + 1] = false -- 입구(남쪽 바깥)
	grid.h[exitC][1] = false -- 출구(북쪽 바깥)
	local H, T = W.wallH, 2
	local nTorch = 0
	grid:build(H, T, function(cf: CFrame, size: Vector3, key: string)
		local wall = part(model, { Name = "Wall", Size = size, CFrame = cf, Color = STONE })
		if string.sub(key, 1, 1) == "h" and rng:NextNumber() < 0.16 and nTorch < 14 then
			nTorch += 1
			local sgn = if rng:NextNumber() < 0.5 then 1 else -1
			torch(model, CFrame.new(cf.Position.X, y + 8, cf.Position.Z + sgn * 1.4), 20)
		end
		return wall
	end)
	local function cellPos(c: number, r: number): Vector3
		return grid:cellPos(c, r)
	end
	-- 입구 칸 바깥: 내려온 계단 자리(막힌 방)
	local entryOut = cellPos(entryC, rows + 1)
	for _, sx in { -1, 1 } do
		part(model, { Name = "Wall", Size = Vector3.new(T, H, cell), CFrame = CFrame.new(entryOut.X + sx * cell / 2, y + H / 2, entryOut.Z), Color = STONE })
	end
	part(model, { Name = "Wall", Size = Vector3.new(cell + T, H, T), CFrame = CFrame.new(entryOut.X, y + H / 2, entryOut.Z + cell / 2), Color = STONE })
	part(model, { Name = "Floor", Size = Vector3.new(cell, 2, cell), CFrame = CFrame.new(entryOut - Vector3.new(0, 1, 0)), Color = STONE_FLOOR })
	torch(model, CFrame.new(entryOut.X, y + 8, entryOut.Z + cell / 2 - 1.4), 20)
	-- 출구 칸 바깥: 위로 가는 계단
	local exitOut = cellPos(exitC, 0)
	for _, sx in { -1, 1 } do
		part(model, { Name = "Wall", Size = Vector3.new(T, H, cell), CFrame = CFrame.new(exitOut.X + sx * cell / 2, y + H / 2, exitOut.Z), Color = STONE })
	end
	part(model, { Name = "Floor", Size = Vector3.new(cell, 2, cell), CFrame = CFrame.new(exitOut - Vector3.new(0, 1, 0)), Color = STONE_FLOOR })
	for i = 0, 5 do
		part(model, { Name = "Step", Size = Vector3.new(cell - 4, 0.8 + i * 0.8, 1.6), CFrame = CFrame.new(exitOut.X, y + (0.8 + i * 0.8) / 2, exitOut.Z - 1 - i * 1.6), Color = STONE_DARK })
	end
	part(model, { Name = "StairDark", Size = Vector3.new(cell, H, 0.5), CFrame = CFrame.new(exitOut.X, y + H / 2, exitOut.Z - cell / 2), Color = Color3.fromRGB(4, 4, 6), Material = Enum.Material.SmoothPlastic })
	local glowEnd = part(model, { Name = "ExitGlow", Size = Vector3.new(4, 4, 0.3), CFrame = CFrame.new(exitOut.X, y + 6, exitOut.Z - cell / 2 + 0.5), Color = Floor4.DOORS.WISDOM.color, Material = Enum.Material.Neon, Transparency = 0.5, CanCollide = false })
	local gl = Instance.new("PointLight")
	gl.Color = Floor4.DOORS.WISDOM.color
	gl.Range = 18
	gl.Parent = glowEnd
	local trig = part(model, { Name = "StairTrigger", Size = Vector3.new(cell - 4, 1, 3), CFrame = CFrame.new(exitOut + Vector3.new(0, 1.2, 2)), Transparency = 1, CanCollide = false, CanQuery = false })
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "ClimbPrompt"
	pr.ActionText = "오르기"
	pr.ObjectText = "지혜의 계단"
	pr.HoldDuration = 0.5
	pr.MaxActivationDistance = 12
	pr.RequiresLineOfSight = false
	pr.Parent = trig
	-- 함정(바닥 가시)·몬스터 자리: 입구·출구 칸과 그 옆은 비운다
	local cells = {}
	for c = 1, cols do
		for r = 1, rows do
			local nearEnds = (c == entryC and r >= rows - 1) or (c == exitC and r <= 2)
			if not nearEnds then
				table.insert(cells, { c, r })
			end
		end
	end
	for i = #cells, 2, -1 do
		local j = rng:NextInteger(1, i)
		cells[i], cells[j] = cells[j], cells[i]
	end
	local spikes = {}
	for i = 1, math.min(W.spikes, #cells) do
		local p = cellPos(cells[i][1], cells[i][2])
		local plate = part(model, { Name = "SpikePlate", Size = Vector3.new(7, 0.12, 7), CFrame = CFrame.new(p + Vector3.new(0, 0.06, 0)), Color = Color3.fromRGB(66, 66, 70), Material = Enum.Material.DiamondPlate, CanCollide = false })
		local tips = {}
		for gx = -1, 1 do
			for gz = -1, 1 do
				table.insert(tips, part(model, {
					Name = "Spike", Size = Vector3.new(0.5, 2.6, 0.5), CFrame = CFrame.new(p + Vector3.new(gx * 2.1, -1.4, gz * 2.1)),
					Color = Color3.fromRGB(150, 150, 156), Material = Enum.Material.Metal, CanCollide = false, CanQuery = false,
				}))
			end
		end
		table.insert(spikes, { pos = p, plate = plate, tips = tips, armedAt = 0, firing = false })
	end
	local packs = {}
	for i = W.spikes + 1, math.min(W.spikes + W.packs, #cells) do
		table.insert(packs, cellPos(cells[i][1], cells[i][2]) + Vector3.new(0, 3, 0))
	end
	model.Parent = rootFolder()
	return {
		model = model,
		arrive = CFrame.lookAt(entryOut + Vector3.new(0, 3, 2), entryOut + Vector3.new(0, 3, -10)),
		prompt = pr, spikes = spikes, packs = packs, nav = grid:nav(),
	}
end

---------------------------------------------------------------- 밀실(운명의 함정)
function Gen.cell(slot: number, y: number)
	local o = Floor4.slotOrigin(slot)
	local c = Vector3.new(o.X, y, o.Z + 120)
	local model = Instance.new("Model")
	model.Name = "LockedCell"
	local S, H = 18, 12
	part(model, { Name = "Floor", Size = Vector3.new(S + 4, 2, S + 4), CFrame = CFrame.new(c - Vector3.new(0, 1, 0)), Color = STONE_FLOOR })
	part(model, { Name = "Ceiling", Size = Vector3.new(S + 4, 2, S + 4), CFrame = CFrame.new(c + Vector3.new(0, H + 1, 0)), Color = STONE_DARK })
	for _, d in { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) } do
		local size = if d.X ~= 0 then Vector3.new(2, H, S + 4) else Vector3.new(S + 4, H, 2)
		part(model, { Name = "Wall", Size = size, CFrame = CFrame.new(c + d * (S / 2 + 1) + Vector3.new(0, H / 2, 0)), Color = STONE })
	end
	torch(model, CFrame.new(c + Vector3.new(0, 6, S / 2 - 0.6)), 12)
	model.Parent = rootFolder()
	return { model = model, arrive = CFrame.lookAt(c + Vector3.new(0, 3, 0), c + Vector3.new(0, 3, -5)) }
end

return Gen
