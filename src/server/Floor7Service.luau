-- 7층 암흑대륙 + 아이스록 (원작 근거·설계 구분은 Config/Floor7.luau 머리말) — 12-03 형태만(지형·효과·부품은 나중에 다시)
--   암흑대륙: 6층 항로의 끝 포탈 → 검은 바다 기슭 → 원귀의 협곡(치유·재생 봉인, 짙은 안개) → 아리베오나 강어귀(안전지대)
--     → 서쪽 판텔리온 유적지(잠든 기계가 뛰쳐나온다) / 강 따라 북쪽 용의 산맥(벨라리오스 레이드) → 회색 벌판(틈새 웨이브, 바이테리온 희귀)
--     → 용의 심처(뼈 평야, 빛조차 없음, 8층 포탈, 본 드래고니안 레이드) / 강어귀 동쪽 불멸의 땅(바이욘 레이드, 죽으면 되살아난 탐험가)
--   아이스록: 6층 그랜드록 동쪽 빙해 → 평야(냉기 내성 −100, 스톤윈터·프로스트 가디언·빙하 거인 레이드) → 얼음 동굴(미로, 메르안 레이드)
--     → 빙하의 눈(나선 싱크홀, 자연 재생 역적용, 바닥에 8층 포탈)
-- 플레이어 속성(클라이언트가 씀): Floor7Field(CANYON·ESTUARY·PANTELION·DRAGON·GREY·NEST·DARK / PLAIN·CAVE·EYE)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor7 = require(ReplicatedStorage.Shared.Config.Floor7)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MonsterService = require(script.Parent.MonsterService)
local SpawnPool = require(script.Parent.SpawnPool)
local CombatService = require(script.Parent.CombatService)
local DungeonRun = require(script.Parent.DungeonRunService)
local PortalGate = require(script.Parent.PortalGate)
local SolidGround = require(script.Parent.SolidGround)
local GridMaze = require(script.Parent.GridMaze)
local Gen5 = require(script.Parent.Floor5Generator)

local Floor7Service = {}
Floor7Service.land = nil :: any
Floor7Service.onEighth = nil :: ((Player) -> boolean)? -- 8층 여명의 땅(Main에서 연결)
local generation = 0
local state: { [Player]: any } = {}
local part = Gen5.part

local DO = Floor7.DARK
local IO = Floor7.ICE
local SKULL_SEE = 55 -- 용의 두개골에 이만큼 다가가면 「목도」

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function plazaCFrame(): CFrame
	local spawn = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	return if spawn then spawn.CFrame + Vector3.new(0, 4, 0) else CFrame.new(0, 6, 0)
end

local function rootOf(player: Player): BasePart?
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function humOf(player: Player): Humanoid?
	local ch = player.Character
	return ch and ch:FindFirstChildOfClass("Humanoid")
end

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function prompt(parent: Instance, action: string, object: string, hold: number): ProximityPrompt
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = action
	pr.ObjectText = object
	pr.HoldDuration = hold
	pr.MaxActivationDistance = 10
	pr.RequiresLineOfSight = false
	pr.Parent = parent
	return pr
end

local function teleport(player: Player, cf: CFrame)
	local ch = player.Character
	if not ch then
		return
	end
	pcall(player.RequestStreamAroundAsync, player, cf.Position, 3)
	ch:PivotTo(cf)
	Remotes.RunEvent:FireClient(player, { t = "face", look = cf.LookVector })
end
Floor7Service.teleport = teleport

local function glow(parent: Instance, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
	return l
end

local function rollPack(rng: Random, comp): { string }
	local ids = {}
	for id, range in comp do
		if Monsters.list[id] then
			for _ = 1, rng:NextInteger(range[1], range[2]) do
				table.insert(ids, id)
			end
		end
	end
	return ids
end

---------------------------------------------------------------- 색·재질
local ROCK = Color3.fromRGB(38, 36, 40) -- 암흑대륙 바위
local ROCK2 = Color3.fromRGB(52, 48, 50)
local GROUND = Color3.fromRGB(46, 44, 46)
local BLACK_SEA = Color3.fromRGB(8, 8, 10) -- 석유가 뒤덮인 듯 검게 물든 바다(원작)
local WATER = Color3.fromRGB(50, 90, 120)
local BONE = Color3.fromRGB(214, 206, 186)
local SNOW = Color3.fromRGB(232, 238, 244)
local ICEC = Color3.fromRGB(170, 206, 230)

-- 세로 벽(협곡 절벽·경계)
local function wallBetween(parent: Instance, a: Vector3, b: Vector3, side: number, w: number, thick: number, h: number, color: Color3)
	local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local len = dir.Magnitude
	dir = dir.Unit
	local perp = Vector3.new(-dir.Z, 0, dir.X)
	local mid = (a + b) / 2 + perp * side * (w / 2 + thick / 2)
	return part(parent, {
		Name = "Cliff", Size = Vector3.new(thick, h, len + 24), CFrame = CFrame.lookAt(mid + Vector3.new(0, h / 2, 0), mid + Vector3.new(0, h / 2, 0) + dir),
		Color = color, Material = Enum.Material.Slate,
	})
end

local function boxWalls(parent: Instance, O: Vector3, B, h: number, color: Color3)
	local cx, cz = (B.x0 + B.x1) / 2, (B.z0 + B.z1) / 2
	local w, l = B.x1 - B.x0, B.z1 - B.z0
	for _, d in {
		{ Vector3.new(cx, 0, B.z0), Vector3.new(w + 20, h, 10) }, { Vector3.new(cx, 0, B.z1), Vector3.new(w + 20, h, 10) },
		{ Vector3.new(B.x0, 0, cz), Vector3.new(10, h, l + 20) }, { Vector3.new(B.x1, 0, cz), Vector3.new(10, h, l + 20) },
	} do
		for _, t in SolidGround.tiles(CFrame.new(O + d[1] + Vector3.new(0, h / 2 - 40, 0)), d[2]) do
			part(parent, { Name = "Edge", Size = t[2], CFrame = t[1], Color = color, Material = Enum.Material.Slate, Transparency = 0.2 })
		end
	end
end

local function stele(parent: Instance, at: Vector3, color: Color3, rune: Color3?): BasePart
	local s = part(parent, { Name = "Stele", Size = Vector3.new(7, 12, 1.6), CFrame = CFrame.new(at + Vector3.new(0, 6, 0)), Color = color, Material = Enum.Material.Slate })
	if rune then
		local r = part(parent, { Name = "Rune", Size = Vector3.new(4.6, 8, 0.2), CFrame = s.CFrame * CFrame.new(0, 0.4, -0.85), Color = rune, Material = Enum.Material.Neon, Transparency = 0.1, CanCollide = false, CanQuery = false })
		glow(r, rune, 18, 1.2)
	end
	return s
end

-- 8층 포탈(원작: 용의 심처에 8층으로 가는 포탈 / 빙하의 눈 바닥은 설계) → 8층 여명의 땅(onEighth)
local function eighthPortal(parent: Instance, at: Vector3, toward: Vector3)
	local slab = stele(parent, at, Color3.fromRGB(46, 40, 42))
	PortalGate.slab(slab, toward)
	local s = PortalGate.before(slab)
	local pr = prompt(s, "들어가기", "8층 · 여명의 땅", 0.5)
	pr.Triggered:Connect(function(p)
		if Floor7Service.onEighth and Floor7Service.onEighth(p) then
			return
		end
		DungeonRun.finish(p, "leave")
		local ch = p.Character
		if ch then
			ch:PivotTo(plazaCFrame())
		end
		notify(p, "8층 「여명의 땅」 준비 중")
	end)
	DungeonRun.addWaitPrompt(s)
	return s
end

---------------------------------------------------------------- 암흑대륙 지형
local function buildDark(folder: Instance, rng: Random, land)
	local f = Instance.new("Folder")
	f.Name = "DarkContinent"
	f.Parent = folder
	local B = Floor7.DARK_BOX
	-- 땅(대륙 전체 한 판) + 검은 바다
	for _, t in SolidGround.tiles(CFrame.new(DO + Vector3.new((B.x0 + B.x1) / 2, -2, (B.z0 + Floor7.BLACK_SEA_Z) / 2)), Vector3.new(B.x1 - B.x0, 4, Floor7.BLACK_SEA_Z - B.z0)) do -- 길이 2180: 한 장이면 2048 로 잘려 양 끝이 빔(12-24)
		part(f, { Name = "Ground", Size = t[2], CFrame = t[1], Color = GROUND, Material = Enum.Material.Slate })
	end
	SolidGround.bedBox(f, CFrame.new(DO + Vector3.new((B.x0 + B.x1) / 2, -8.5, (Floor7.BLACK_SEA_Z + B.z1) / 2 + 10)), Vector3.new(B.x1 - B.x0, 8, B.z1 - Floor7.BLACK_SEA_Z + 20)) -- 검은 바다 얕은 바닥
	part(f, { Name = "BlackSea", Size = Vector3.new(B.x1 - B.x0, 2, B.z1 - Floor7.BLACK_SEA_Z + 200), CFrame = CFrame.new(DO + Vector3.new((B.x0 + B.x1) / 2, -2.5, (Floor7.BLACK_SEA_Z + B.z1) / 2 + 100)), Color = BLACK_SEA, Material = Enum.Material.Glass, Reflectance = 0.15, CanCollide = false })
	boxWalls(f, DO, B, 160, ROCK)

	-- 원귀의 협곡: 해안 절벽 사이 좁은 기슭 → 굽이치는 협곡(양쪽 절벽)
	local path = {}
	for _, p in Floor7.CANYON_PATH do
		table.insert(path, DO + p)
	end
	local W, H = Floor7.CANYON_W, Floor7.CLIFF_H
	for i = 1, #path - 1 do
		for _, side in { -1, 1 } do
			wallBetween(f, path[i], path[i + 1], side, W, 150, H + rng:NextNumber(-8, 14), if i % 2 == 0 then ROCK else ROCK2)
		end
	end
	-- 해안선 절벽(모든 해안선이 절벽 — 원작): 기슭 양옆을 막는다
	local shore = path[1]
	for _, side in { -1, 1 } do
		part(f, { Name = "SeaCliff", Size = Vector3.new(260, H + 20, 60), CFrame = CFrame.new(shore + Vector3.new(side * (W / 2 + 130 + 40), (H + 20) / 2, 20)), Color = ROCK, Material = Enum.Material.Slate })
	end
	part(f, { Name = "Shore", Size = Vector3.new(W + 90, 1, 70), CFrame = CFrame.new(shore + Vector3.new(0, 0.1, 25)), Color = Color3.fromRGB(30, 28, 30), Material = Enum.Material.Pebble })
	-- 안개 속 바위(형태만)
	for i = 1, #path - 1 do
		for _ = 1, 3 do
			local t = rng:NextNumber(0.15, 0.85)
			local p = path[i]:Lerp(path[i + 1], t)
			local dir = (path[i + 1] - path[i]).Unit
			local perp = Vector3.new(-dir.Z, 0, dir.X)
			local q = p + perp * rng:NextNumber(-W * 0.35, W * 0.35)
			part(f, { Name = "Boulder", Size = Vector3.new(rng:NextNumber(3, 7), rng:NextNumber(2, 5), rng:NextNumber(3, 7)), CFrame = CFrame.new(q + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = ROCK2, Material = Enum.Material.Slate })
		end
	end
	land.canyonPath = path
	land.start.DARK = CFrame.lookAt(shore + Vector3.new(0, 5, 22), shore + Vector3.new(0, 5, -40))
	land.queenAt = shore + Vector3.new(-30, 0, 30)

	-- 아리베오나 강어귀: 폭포가 쏟아지는 호수 + 강(용의 산맥까지) — 안전지대
	local E = Floor7.FIELDS.ESTUARY
	local ec = DO + E.c
	part(f, { Name = "Lake", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 150, 150), CFrame = CFrame.new(ec + Vector3.new(0, 0.15, -10)) * CFrame.Angles(0, 0, math.pi / 2), Color = WATER, Material = Enum.Material.Glass, Transparency = 0.25, CanCollide = false, CanQuery = false })
	part(f, { Name = "FallCliff", Size = Vector3.new(120, 80, 30), CFrame = CFrame.new(ec + Vector3.new(-60, 40, -110)), Color = ROCK2, Material = Enum.Material.Slate })
	local fall = part(f, { Name = "Waterfall", Size = Vector3.new(26, 78, 2), CFrame = CFrame.new(ec + Vector3.new(-50, 40, -94)), Color = Color3.fromRGB(150, 200, 230), Material = Enum.Material.Glass, Transparency = 0.3, CanCollide = false, CanQuery = false })
	glow(fall, Color3.fromRGB(150, 200, 255), 40, 0.8)
	part(f, { Name = "River", Size = Vector3.new(22, 0.3, 300), CFrame = CFrame.new(DO + Vector3.new(30, 0.15, 70)), Color = WATER, Material = Enum.Material.Glass, Transparency = 0.25, CanCollide = false, CanQuery = false })
	local wait = stele(f, ec + Vector3.new(50, 0, 40), Color3.fromRGB(150, 150, 160))
	DungeonRun.addWaitPrompt(wait)
	-- 판텔리온으로 가는 길·강어귀 둘레 바위
	for k = 0, 13 do
		local a = k / 14 * math.pi * 2
		if math.abs(math.cos(a)) < 0.75 then -- 남북(협곡·강)과 서쪽(판텔리온)은 트였다
			local p = ec + Vector3.new(math.cos(a), 0, math.sin(a)) * (E.r + 10)
			if math.cos(a) > -0.3 then
				part(f, { Name = "Rock", Size = Vector3.new(30, rng:NextNumber(24, 44), 30), CFrame = CFrame.new(p + Vector3.new(0, 15, 0)) * CFrame.Angles(0, a, 0), Color = ROCK2, Material = Enum.Material.Slate })
			end
		end
	end

	-- 판텔리온 유적지: 무너진 석조 기둥·벽·바닥 + 가운데 연구소(형태만)
	local P = Floor7.FIELDS.PANTELION
	local pc = DO + P.c
	part(f, { Name = "Plaza", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, P.r * 2, P.r * 2), CFrame = CFrame.new(pc + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(90, 88, 92), Material = Enum.Material.Cobblestone })
	part(f, { Name = "Lab", Size = Vector3.new(46, 22, 34), CFrame = CFrame.new(pc + Vector3.new(0, 11, -40)), Color = Color3.fromRGB(110, 112, 120), Material = Enum.Material.DiamondPlate })
	local core = part(f, { Name = "LabCore", Size = Vector3.new(6, 6, 6), CFrame = CFrame.new(pc + Vector3.new(0, 26, -40)), Color = Color3.fromRGB(120, 220, 255), Material = Enum.Material.Neon, Shape = Enum.PartType.Ball, CanCollide = false })
	glow(core, Color3.fromRGB(120, 220, 255), 50, 1)
	for _ = 1, 26 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(30, P.r - 10)
		local p = pc + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		if rng:NextNumber() < 0.6 then
			local h = rng:NextNumber(6, 24)
			part(f, { Name = "Pillar", Size = Vector3.new(3.4, h, 3.4), CFrame = CFrame.new(p + Vector3.new(0, h / 2, 0)) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), 0, rng:NextNumber(-0.12, 0.12)), Color = Color3.fromRGB(150, 146, 140), Material = Enum.Material.Limestone })
		else
			part(f, { Name = "Ruin", Size = Vector3.new(rng:NextNumber(10, 22), rng:NextNumber(4, 9), 2), CFrame = CFrame.new(p + Vector3.new(0, 3, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = Color3.fromRGB(130, 126, 120), Material = Enum.Material.Limestone })
		end
	end
	land.pantelion = pc

	-- 용의 산맥: 봉우리 고리(남쪽 강·북쪽 회색 벌판 쪽은 트임) + 가운데 고원(벨라리오스 자리)
	local D = Floor7.FIELDS.DRAGON
	local dc = DO + D.c
	for k = 0, 17 do
		local a = k / 18 * math.pi * 2
		local s = math.sin(a) -- +Z 남 / −Z 북
		if math.abs(math.cos(a)) > 0.3 or math.abs(s) < 0.9 then
			local rr = D.r - 30 + rng:NextNumber(-10, 10)
			local h = rng:NextNumber(70, 130)
			local p = dc + Vector3.new(math.cos(a) * rr, 0, math.sin(a) * rr)
			part(f, { Name = "Peak", Size = Vector3.new(60, h, 60), CFrame = CFrame.new(p + Vector3.new(0, h / 2 - 6, 0)) * CFrame.Angles(0, a + 0.785, 0), Color = Color3.fromRGB(56, 44, 44), Material = Enum.Material.Basalt })
		end
	end
	part(f, { Name = "Plateau", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 110, 110), CFrame = CFrame.new(dc + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(70, 50, 48), Material = Enum.Material.Basalt })
	land.lair = dc + Vector3.new(0, 3, 0)

	-- 회색 벌판: 잿빛 땅 + 가뭄철 논밭처럼 갈라진 틈(웨이브가 기어오르는 자리)
	local G = Floor7.FIELDS.GREY
	local gc = DO + G.c
	part(f, { Name = "GreyPlain", Size = Vector3.new(G.hx * 2, 0.4, G.hz * 2), CFrame = CFrame.new(gc + Vector3.new(0, 0.2, 0)), Color = Color3.fromRGB(110, 110, 112), Material = Enum.Material.Ground })
	land.cracks = {}
	for _ = 1, Floor7.GREY_CRACKS do
		local p = gc + Vector3.new(rng:NextNumber(-G.hx + 30, G.hx - 30), 0, rng:NextNumber(-G.hz + 30, G.hz - 30))
		for k = 1, 4 do
			part(f, { Name = "Crack", Size = Vector3.new(1.4, 0.3, rng:NextNumber(6, 12)), CFrame = CFrame.new(p + Vector3.new(rng:NextNumber(-4, 4), 0.45, rng:NextNumber(-4, 4))) * CFrame.Angles(0, rng:NextNumber(0, 3) + k, 0), Color = Color3.fromRGB(24, 22, 24), Material = Enum.Material.Slate, CanCollide = false })
		end
		table.insert(land.cracks, p)
	end

	-- 용의 심처: 거대한 척추뼈·두개골·뼛조각 평야, 빛조차 없다 + 8층 포탈
	local N = Floor7.FIELDS.NEST
	local nc = DO + N.c
	part(f, { Name = "BoneField", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, N.r * 2, N.r * 2), CFrame = CFrame.new(nc + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(60, 58, 54), Material = Enum.Material.Pebble })
	for k = 0, 11 do
		local p = nc + Vector3.new(-120 + k * 20, 0, 40 + math.sin(k * 0.6) * 16)
		part(f, { Name = "Vertebra", Size = Vector3.new(10, 14, 12), CFrame = CFrame.new(p + Vector3.new(0, 7, 0)), Color = BONE, Material = Enum.Material.Limestone })
		part(f, { Name = "Rib", Size = Vector3.new(2, 2, 40), CFrame = CFrame.new(p + Vector3.new(0, 14, 0)) * CFrame.Angles(0.9, 0, 0), Color = BONE, Material = Enum.Material.Limestone, CanCollide = false })
	end
	-- 척추 머리 쪽 끝: 거대한 용의 두개골(12-10 사용자: 「신화적인 발견 3/5」 자리, 형태만 — 그래픽은 나중)
	--   주둥이는 서쪽(−X), 아래턱은 땅에 반쯤 묻혀 벌어져 있다
	do
		local sc = nc + Vector3.new(-158, 0, 34)
		local face = CFrame.new(sc) * CFrame.Angles(0, math.rad(8), 0)
		local function bone(name, size, off, ang, shape)
			part(f, { Name = name, Size = size, CFrame = face * CFrame.new(off) * (ang or CFrame.identity), Color = BONE, Material = Enum.Material.Limestone, Shape = shape })
		end
		bone("SkullCrown", Vector3.new(26, 26, 26), Vector3.new(6, 13, 0), nil, Enum.PartType.Ball) -- 머리통
		bone("SkullBrow", Vector3.new(14, 7, 26), Vector3.new(-6, 20, 0), CFrame.Angles(0, 0, math.rad(-12)))
		bone("Snout", Vector3.new(34, 11, 16), Vector3.new(-22, 10, 0), CFrame.Angles(0, 0, math.rad(-8))) -- 위턱
		bone("SnoutTip", Vector3.new(10, 9, 12), Vector3.new(-40, 7.5, 0), CFrame.Angles(0, 0, math.rad(-14)))
		bone("Jaw", Vector3.new(36, 5, 14), Vector3.new(-18, 1.2, 0), CFrame.Angles(0, 0, math.rad(5))) -- 아래턱(땅에 반쯤)
		for i = 0, 5 do -- 이빨: 위턱 아래로
			for _, s in { -1, 1 } do
				bone("Fang", Vector3.new(1.6, 4.5, 1.6), Vector3.new(-36 + i * 5, 3.8, s * 6.2), CFrame.Angles(math.rad(180), 0, 0), Enum.PartType.Block)
			end
		end
		for _, s in { -1, 1 } do
			-- 눈구멍(검은 구멍)
			part(f, { Name = "EyeSocket", Shape = Enum.PartType.Ball, Size = Vector3.new(7, 7, 7), CFrame = face * CFrame.new(-2, 16, s * 11.5), Color = Color3.fromRGB(8, 8, 10), Material = Enum.Material.Slate, CanCollide = false })
			-- 뿔: 뒤로 길게 휘어 올라감(세 마디)
			local hp = Vector3.new(14, 22, s * 9)
			for k = 0, 2 do
				local len = 16 - k * 3
				bone("Horn", Vector3.new(len, 4.2 - k, 4.2 - k), hp + Vector3.new(len / 2, k * 4, s * k * 1.5), CFrame.Angles(0, 0, math.rad(22 + k * 18)))
				hp += Vector3.new(len * 0.85, len * 0.45, s * 1.5)
			end
		end
		land.dragonSkull = sc
	end
	for _ = 1, 30 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(10, N.r - 10)
		local p = nc + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		if rng:NextNumber() < 0.4 then
			part(f, { Name = "Skull", Shape = Enum.PartType.Ball, Size = Vector3.new(4, 4, 4) * rng:NextNumber(0.8, 2.2), CFrame = CFrame.new(p + Vector3.new(0, 1.5, 0)), Color = BONE, Material = Enum.Material.Limestone })
		else
			part(f, { Name = "Shard", Size = Vector3.new(0.8, 0.8, rng:NextNumber(3, 8)), CFrame = CFrame.new(p + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0.2), Color = BONE, Material = Enum.Material.Limestone, CanCollide = false })
		end
	end
	eighthPortal(f, nc + Vector3.new(0, 0.6, -N.r + 30), nc) -- 심처 가운데에서 걸어온다(전에는 벽 쪽을 봤음)
end

---------------------------------------------------------------- 아이스록 지형
local function buildIce(folder: Instance, rng: Random, land)
	local f = Instance.new("Folder")
	f.Name = "IceRock"
	f.Parent = folder
	local B = Floor7.ICE_BOX
	local C = Floor7.CAVE_GRID
	local caveC = IO + Floor7.ICE_FIELDS.CAVE.c
	local mazeW, mazeL = C.cols * C.cell, C.rows * C.cell
	local caveS = caveC.Z + mazeL / 2 -- 동굴 남쪽 끝(입구)
	local caveN = caveC.Z - mazeL / 2 -- 북쪽 끝(출구)
	boxWalls(f, IO, B, 200, Color3.fromRGB(190, 210, 226))
	-- 얼어붙은 바다(빙해) 기슭 + 평야
	part(f, { Name = "FrozenSea", Size = Vector3.new(B.x1 - B.x0, 2, 120), CFrame = CFrame.new(IO + Vector3.new(0, -1, B.z1 - 60)), Color = ICEC, Material = Enum.Material.Glacier })
	local plainLen = (IO.Z + B.z1 - 120) - caveS
	part(f, { Name = "Snowfield", Size = Vector3.new(B.x1 - B.x0, 4, plainLen), CFrame = CFrame.new(Vector3.new(IO.X, -2, caveS + plainLen / 2)), Color = SNOW, Material = Enum.Material.Snow })
	for _ = 1, 40 do
		local p = IO + Vector3.new(rng:NextNumber(B.x0 + 30, B.x1 - 30), 0, rng:NextNumber(Floor7.ICE_FIELDS.CAVE.c.Z + 200, B.z1 - 150))
		if rng:NextNumber() < 0.5 then
			part(f, { Name = "Drift", Shape = Enum.PartType.Ball, Size = Vector3.new(rng:NextNumber(10, 26), rng:NextNumber(4, 8), rng:NextNumber(10, 26)), CFrame = CFrame.new(p + Vector3.new(0, 0.5, 0)), Color = SNOW, Material = Enum.Material.Snow })
		else
			local h = rng:NextNumber(6, 18)
			part(f, { Name = "IceSpike", Size = Vector3.new(2.4, h, 2.4), CFrame = CFrame.new(p + Vector3.new(0, h / 2, 0)) * CFrame.Angles(rng:NextNumber(-0.25, 0.25), 0, rng:NextNumber(-0.25, 0.25)), Color = ICEC, Material = Enum.Material.Ice })
		end
	end
	local shore = IO + Vector3.new(0, 0, B.z1 - 140)
	land.start.ICE = CFrame.lookAt(shore + Vector3.new(0, 5, 0), shore + Vector3.new(0, 5, -40))
	local wait = stele(f, shore + Vector3.new(24, 0, -10), Color3.fromRGB(180, 196, 210))
	DungeonRun.addWaitPrompt(wait)

	-- 얼음 동굴: 대륙 중심 산맥 아래 미로(원작). 미끄러운 바닥(얼음), 천장 위는 얼음산
	local grid = GridMaze.new(C.cols, C.rows, C.cell, Vector3.new(caveC.X, IO.Y, caveC.Z))
	local mid = math.ceil(C.cols / 2)
	grid:carve(rng, mid, C.rows, 0.12)
	grid.h[mid][C.rows + 1] = false -- 남쪽 입구
	grid.h[mid][1] = false -- 북쪽 출구(빙하의 눈으로)
	part(f, { Name = "CaveFloor", Size = Vector3.new(mazeW + 4, 2, mazeL + 4), CFrame = CFrame.new(caveC + Vector3.new(0, -1, 0)), Color = ICEC, Material = Enum.Material.Ice })
	part(f, { Name = "CaveCeiling", Size = Vector3.new(mazeW + 4, 2, mazeL + 4), CFrame = CFrame.new(caveC + Vector3.new(0, C.wallH + 1, 0)), Color = Color3.fromRGB(120, 150, 176), Material = Enum.Material.Glacier })
	grid:build(C.wallH, 3, function(cf, size)
		return part(f, { Name = "IceWall", Size = size, CFrame = cf, Color = Color3.fromRGB(150, 190, 220), Material = Enum.Material.Glacier })
	end)
	-- 산(동굴 위와 양옆을 막는다: 동굴로만 지나간다)
	for _, side in { -1, 1 } do
		local w = (B.x1 - B.x0) / 2 - mazeW / 2
		part(f, { Name = "Mountain", Size = Vector3.new(w, 160, mazeL + 40), CFrame = CFrame.new(Vector3.new(caveC.X + side * (mazeW / 2 + w / 2), IO.Y + 80, caveC.Z)), Color = Color3.fromRGB(200, 214, 228), Material = Enum.Material.Glacier })
	end
	part(f, { Name = "Summit", Size = Vector3.new(mazeW + 40, 120, mazeL + 40), CFrame = CFrame.new(caveC + Vector3.new(0, C.wallH + 2 + 60, 0)), Color = Color3.fromRGB(214, 226, 238), Material = Enum.Material.Glacier })
	for k = 1, 8 do
		local l = part(f, { Name = "CaveGlow", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(grid:cellPos(rng:NextInteger(1, C.cols), rng:NextInteger(1, C.rows)) + Vector3.new(0, C.wallH - 2, 0)), Transparency = 1, CanCollide = false, CanQuery = false })
		glow(l, Color3.fromRGB(130, 200, 255), 34, 0.8)
		local _ = k
	end
	land.caveGrid = grid
	land.caveNav = grid:nav()

	-- 빙하의 눈: 거대한 싱크홀. 원기둥 벽, 바깥 샛길을 나선 계단처럼 돌아 내려간다(원작). 바닥에 8층 포탈(설계)
	local S = Floor7.EYE_SHAPE
	local ec = IO + Floor7.ICE_FIELDS.EYE.c
	-- 동굴 출구 → 구멍 가장자리까지 땅
	local rimN = ec.Z + S.r + 60
	part(f, { Name = "CaveExit", Size = Vector3.new(60, 4, caveN - rimN + 10), CFrame = CFrame.new(Vector3.new(ec.X, IO.Y - 2, (caveN + rimN) / 2)), Color = SNOW, Material = Enum.Material.Snow })
	-- 가장자리 고리(구멍 둘레 땅)
	local RING = 28
	for k = 0, RING - 1 do
		local a = (k + 0.5) / RING * math.pi * 2
		local rr = S.r + 30
		local p = ec + Vector3.new(math.cos(a) * rr, 0, math.sin(a) * rr)
		part(f, { Name = "Rim", Size = Vector3.new(62, 4, 2 * math.pi * (rr + 31) / RING + 2), CFrame = CFrame.lookAt(p + Vector3.new(0, -2, 0), ec + Vector3.new(0, -2, 0)) * CFrame.Angles(0, math.pi / 2, 0), Color = SNOW, Material = Enum.Material.Snow })
	end
	-- 동굴 출구 길 양옆과 고리 바깥을 막음(12-24: 옆으로 나가면 바닥이 없었음)
	local OUT = S.r + 58
	for _, sx in { -1, 1 } do
		SolidGround.wall(f, Vector3.new(ec.X + sx * 31.5, 0, caveN + 4), Vector3.new(ec.X + sx * 31.5, 0, ec.Z + math.sqrt(OUT * OUT - 31.5 ^ 2) + 3), IO.Y - 4, IO.Y + 60)
	end
	SolidGround.ring(f, ec, OUT, IO.Y - 4, IO.Y + 60, math.pi / 2, math.asin(30.5 / OUT))
	-- 원기둥 벽(구멍 안쪽 벽) — 샛길이 붙는 바깥쪽
	local WALLN = 36
	for k = 0, WALLN - 1 do
		local a = (k + 0.5) / WALLN * math.pi * 2
		local p = ec + Vector3.new(math.cos(a) * (S.r + 2), 0, math.sin(a) * (S.r + 2))
		part(f, { Name = "EyeWall", Size = Vector3.new(4, S.depth + 4, 2 * math.pi * S.r / WALLN + 3), CFrame = CFrame.lookAt(p + Vector3.new(0, -(S.depth + 4) / 2, 0), ec + Vector3.new(0, -(S.depth + 4) / 2, 0)) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(150, 186, 214), Material = Enum.Material.Glacier })
	end
	-- 나선 샛길: 북쪽(동굴 쪽) 가장자리에서 시작해 돌아 내려간다
	local STEPS = math.floor(48 * S.turns)
	local a0 = math.pi / 2 -- +Z(남·동굴 쪽)
	local spots = {}
	for k = 0, STEPS - 1 do
		local t0, t1 = k / STEPS, (k + 1) / STEPS
		local aa, ab = a0 + t0 * S.turns * math.pi * 2, a0 + t1 * S.turns * math.pi * 2
		local rr = S.r - S.rampW / 2
		local pa = ec + Vector3.new(math.cos(aa) * rr, -t0 * S.depth, math.sin(aa) * rr)
		local pb = ec + Vector3.new(math.cos(ab) * rr, -t1 * S.depth, math.sin(ab) * rr)
		local len = (pb - pa).Magnitude
		part(f, { Name = "Ramp", Size = Vector3.new(S.rampW, 1.6, len + 1.5), CFrame = CFrame.lookAt((pa + pb) / 2 - Vector3.new(0, 0.8, 0), pb - Vector3.new(0, 0.8, 0)), Color = Color3.fromRGB(196, 220, 236), Material = Enum.Material.Snow })
		if k % math.floor(STEPS / (Floor7.EYE_SPOTS + 1)) == 0 and k > 6 then
			table.insert(spots, pa + Vector3.new(0, 1, 0))
		end
		if k % 12 == 0 then
			local l = part(f, { Name = "EyeGlow", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(pa + Vector3.new(0, 6, 0)), Transparency = 1, CanCollide = false, CanQuery = false })
			glow(l, Color3.fromRGB(140, 200, 255), 30, 0.7)
		end
	end
	part(f, { Name = "EyeFloor", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, S.r * 2 + 4, S.r * 2 + 4), CFrame = CFrame.new(ec + Vector3.new(0, -S.depth - 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = ICEC, Material = Enum.Material.Glacier })
	eighthPortal(f, ec + Vector3.new(0, -S.depth, 0), ec + Vector3.new(math.cos(a0 + S.turns * math.pi * 2), 0, math.sin(a0 + S.turns * math.pi * 2)) * S.r) -- 샛길 끝을 봄
	land.eyeSpots = spots
	land.eyeBottom = ec + Vector3.new(0, -S.depth, 0)
end

---------------------------------------------------------------- 몬스터
local function groundAt(p: Vector3): Vector3
	return Vector3.new(p.X, p.Y + 3, p.Z)
end

local function spawnPackAt(land, comp, spot: Vector3, gen: number, opts, after: ((any) -> ())?, respawn: number?, pool, index: number?, packs)
	local entries = {}
	for _, id in rollPack(land.rng, comp) do
		local a = land.rng:NextNumber(0, math.pi * 2)
		table.insert(entries, { id = id, pos = groundAt(spot + Vector3.new(math.cos(a), 0, math.sin(a)) * land.rng:NextNumber(1, 6)) })
	end
	local group
	group = MonsterService.spawnMixed(entries, function()
		task.delay(respawn or Floor7.RESPAWN, function()
			if generation == gen then
				if pool and index then -- 12-23 비어 있는 다른 자리 + 구성 다시 고름
					local s2, i2 = pool:move(index)
					spawnPackAt(land, packs[land.rng:NextInteger(1, #packs)], s2, gen, opts, after, respawn, pool, i2, packs)
				else
					spawnPackAt(land, comp, spot, gen, opts, after, respawn)
				end
			end
		end)
	end, opts)
	if after then
		after(group)
	end
	return group
end

local function packLoop(land, packs, spots: { Vector3 }, gen: number, opts, after)
	local pool = SpawnPool.new(spots)
	pool:fill(function(spot, i)
		spawnPackAt(land, packs[land.rng:NextInteger(1, #packs)], spot, gen, opts, after, nil, pool, i, packs)
	end)
end

local startBelarios -- 아래(벨라리오스 패턴)
local function spawnBelarios(land, gen: number)
	local rec = MonsterService.spawn(Floor7.BELARIOS.id, land.lair, false)
	if rec then
		land.belarios = rec
		task.spawn(startBelarios, rec, gen)
	end
end

-- 벨라리오스가 쓰러지면 한참 뒤 다시(형태만)
table.insert(MonsterService.killListeners, function(rec)
	local land = Floor7Service.land
	if land and rec == land.belarios then
		land.belarios = nil
		local gen = generation
		task.delay(Floor7.BELARIOS.respawn, function()
			if generation == gen and Floor7Service.land == land then
				spawnBelarios(land, gen)
			end
		end)
	end
	if rec.greyWave then
		rec.greyWave.alive -= 1
	end
end)

local function populate(land, gen: number)
	local rng = land.rng
	-- 원귀의 협곡: 협곡 길을 따라
	local spots = {}
	local path = land.canyonPath
	for _ = 1, Floor7.CANYON_SPOTS do
		local i = rng:NextInteger(2, #path - 1)
		table.insert(spots, path[i]:Lerp(path[i + 1], rng:NextNumber(0.1, 0.9)))
	end
	packLoop(land, Floor7.CANYON_PACKS, spots, gen, { noNav = true })
	spawnPackAt(land, { [Floor7.MERMAID_QUEEN] = { 1, 1 } }, land.queenAt, gen, { noNav = true }, nil, 300)
	-- 판텔리온: 잠든 기계들(침입자를 감지하면 뛰쳐나온다)
	spots = {}
	local P = Floor7.FIELDS.PANTELION
	for _ = 1, Floor7.PANTELION_SPOTS do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(30, P.r - 20)
		table.insert(spots, land.pantelion + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d))
	end
	packLoop(land, Floor7.PANTELION_PACKS, spots, gen, { noNav = true }, function(group)
		for _, rec in group.members do
			rec.dormant = true
			rec.pantelion = true
		end
	end)
	-- 용의 산맥: 벨라리오스
	spawnBelarios(land, gen)
	-- 아이스록 평야
	spots = {}
	local PL = Floor7.ICE_FIELDS.PLAIN
	for _ = 1, Floor7.PLAIN_SPOTS do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(40, PL.r - 30)
		table.insert(spots, IO + PL.c + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d))
	end
	packLoop(land, Floor7.PLAIN_PACKS, spots, gen, { noNav = true })
	-- 얼음 동굴: 미로 칸(입구 칸 빼고)
	spots = {}
	local grid = land.caveGrid
	for _ = 1, Floor7.CAVE_SPOTS do
		local c, r = rng:NextInteger(1, grid.cols), rng:NextInteger(1, grid.rows - 1)
		table.insert(spots, grid:cellPos(c, r))
	end
	packLoop(land, Floor7.CAVE_PACKS, spots, gen, { nav = land.caveNav })
	-- 빙하의 눈: 나선 샛길 위(대부분 나는 몬스터)
	packLoop(land, Floor7.EYE_PACKS, land.eyeSpots, gen, { noNav = true })
end


---------------------------------------------------------------- 3등급 레이드 패턴(12-03 저녁) — 이름이 원작인 것은 표시, 효과·수치는 설계
local function fxAll(ev)
	Remotes.CombatEvent:FireAllClients(ev)
end
local function nearPos(pos: Vector3, r: number): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		local pr = rootOf(p)
		if pr and flat(pr.Position, pos) <= r and math.abs(pr.Position.Y - pos.Y) < 40 then
			table.insert(out, p)
		end
	end
	return out
end
local function noteAt(pos: Vector3, r: number, text: string)
	for _, p in nearPos(pos, r) do
		Remotes.CombatEvent:FireClient(p, { t = "note", text = text })
	end
end
local function setHp(rec, hp: number)
	rec.hp = math.clamp(hp, 1, rec.def.hp)
	rec.hum.Health = rec.hp
	rec.fill.Size = UDim2.fromScale(math.clamp(rec.hp / rec.def.hp, 0, 1), 1)
	rec.model:SetAttribute("Hp", rec.hp)
end
local function groundOf(rec): number
	return rec.root.Position.Y - rec.root.Size.Y / 2 - (rec.hum.HipHeight or 0)
end
local function pickTarget(rec, r: number): BasePart?
	local who = nearPos(rec.root.Position, r)
	if #who == 0 then
		return nil
	end
	return rootOf(who[math.random(#who)])
end
local function flatUnit(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 0.05 then f.Unit else Vector3.new(0, 0, -1)
end
-- 원: center 에 r 표시 → windup 뒤 피해(+상태)
local function circleAt(rec, center: Vector3, r: number, windup: number, mult: number, color: Color3, element: string?, status, after: (() -> ())?)
	local gy = groundOf(rec)
	fxAll({ t = "zone", pos = Vector3.new(center.X, gy + 0.3, center.Z), r = r, color = color, hold = windup, dur = 0.2 })
	task.delay(windup, function()
		if rec.dead then
			return
		end
		fxAll({ t = "burst", pos = Vector3.new(center.X, gy + 2, center.Z), r = r, color = color, dur = 0.5 })
		for _, p in nearPos(center, r) do
			CombatService.damagePlayer(p, rec.def.atk * mult, center, { source = rec, magic = element ~= nil, element = element })
			if status and MonsterService.statusPlayer then
				MonsterService.statusPlayer(p, status)
			end
		end
		if after then
			after()
		end
	end)
end
-- 부채꼴: 대상 쪽으로 range·half(도)
local function coneAt(rec, tr: BasePart, range: number, halfDeg: number, windup: number, mult: number, color: Color3, element: string?, status)
	rec.attacking = true
	rec.hum:MoveTo(rec.root.Position)
	local c = rec.root.Position
	local look = flatUnit(tr.Position - c)
	rec.root.CFrame = CFrame.lookAt(c, c + look)
	local half = math.rad(halfDeg)
	local gy = groundOf(rec)
	for d = 8, range, 8 do
		for k = -2, 2 do
			local g = c + (CFrame.Angles(0, k / 2 * half, 0) * look) * d
			fxAll({ t = "zone", pos = Vector3.new(g.X, gy + 0.3, g.Z), r = 2.5 + d * 0.12, color = color, hold = windup, dur = 0.2 })
		end
	end
	task.delay(windup, function()
		rec.attacking = false
		if rec.dead then
			return
		end
		for d = 8, range, 8 do
			local g = c + look * d
			fxAll({ t = "burst", pos = Vector3.new(g.X, gy + 2, g.Z), r = 3 + d * 0.1, color = color, dur = 0.5 })
		end
		for _, p in nearPos(c, range) do
			local pr = rootOf(p)
			if pr then
				local to = Vector3.new(pr.Position.X - c.X, 0, pr.Position.Z - c.Z)
				if to.Magnitude > 0.1 and math.acos(math.clamp(to.Unit:Dot(look), -1, 1)) <= half then
					CombatService.damagePlayer(p, rec.def.atk * mult, c, { source = rec, magic = element ~= nil, element = element })
					if status and MonsterService.statusPlayer then
						MonsterService.statusPlayer(p, status)
					end
				end
			end
		end
	end)
end
-- 직선: 대상 쪽으로 len, 폭 w
local function lineAt(rec, tr: BasePart, len: number, w: number, windup: number, mult: number, color: Color3, element: string?, status)
	rec.attacking = true
	rec.hum:MoveTo(rec.root.Position)
	local c = rec.root.Position
	local look = flatUnit(tr.Position - c)
	local gy = groundOf(rec)
	local pts = {}
	for d = 6, len, 6 do
		local g = c + look * d
		table.insert(pts, g)
		fxAll({ t = "zone", pos = Vector3.new(g.X, gy + 0.3, g.Z), r = w, color = color, hold = windup, dur = 0.15 })
	end
	task.delay(windup, function()
		rec.attacking = false
		if rec.dead then
			return
		end
		local hit = {}
		for _, g in pts do
			fxAll({ t = "burst", pos = Vector3.new(g.X, gy + 2, g.Z), r = w, color = color, dur = 0.4 })
			for _, p in nearPos(g, w) do
				if not hit[p] then
					hit[p] = true
					CombatService.damagePlayer(p, rec.def.atk * mult, c, { source = rec, magic = element ~= nil, element = element })
					if status and MonsterService.statusPlayer then
						MonsterService.statusPlayer(p, status)
					end
				end
			end
		end
	end)
end

local ICEC, DARKC, BONEC = Color3.fromRGB(190, 230, 255), Color3.fromRGB(130, 90, 180), Color3.fromRGB(214, 206, 186)
-- 레이드별 특수 패턴(설계): { cd, fn(rec, tr, mult) }
local RAID_PATTERNS = {
	BoneDragonianLord = {
		{ cd = 15, fn = function(rec, tr, m) coneAt(rec, tr, 40, 30, 1.3, 1.8 * m, BONEC, "dark", { slow = { mult = 0.7, dur = 2 } }) end, note = "뼈 숨결" },
	},
	StoneWinter = {
		{ cd = 26, fn = function(rec, tr, m) -- 빙벽: 12초 받는 피해 −40%
			rec.drUntil = os.clock() + 12
			rec.dr = 0.4
			fxAll({ t = "burst", pos = rec.root.Position, r = 12, color = ICEC, dur = 0.8 })
		end, note = "빙벽" },
		{ cd = 18, fn = function(rec, tr, m) circleAt(rec, rec.root.Position, 22, 1.6, 1.4 * m, ICEC, "frost", { slow = { mult = 0.6, dur = 3 } }) end, note = "눈사태" },
	},
	FrostGuardian = {
		{ cd = 11, fn = function(rec, tr, m) lineAt(rec, tr, 36, 4, 1.1, 1.9 * m, ICEC, "frost", { slow = { mult = 0.5, dur = 2 } }) end, note = "빙결 창" },
		{ cd = 20, fn = function(rec, tr, m) circleAt(rec, rec.root.Position, 16, 1.3, 0.9 * m, ICEC, "frost", { root = 2 }) end, note = "얼음 감옥" },
	},
	GlacierGiant = {
		{ cd = 9, fn = function(rec, tr, m) circleAt(rec, tr.Position, 8, 1.6, 1.8 * m, ICEC, "frost", { slow = { mult = 0.6, dur = 3 } }) end, note = "빙하 던지기" },
		{ cd = 22, fn = function(rec, tr, m) circleAt(rec, rec.root.Position, 24, 1.5, 0.8 * m, ICEC, "frost", { slow = { mult = 0.5, dur = 4 } }) end, note = "한파" },
	},
	Meran = {
		{ cd = 13, fn = function(rec, tr, m) coneAt(rec, tr, 34, 32, 1.2, 1.8 * m, ICEC, "frost", { slow = { mult = 0.6, dur = 2.5 } }) end, note = "서리 숨결" },
	},
}
-- 바이욘(원작: 정수를 써서 싸우고 개체마다 조합이 다르며, 공통으로 [초월]) → 나올 때마다 아래에서 셋
local BAYON_POOL = {
	{ cd = 12, fn = function(rec, tr, m) coneAt(rec, tr, 34, 28, 1.2, 1.8 * m, DARKC, "dark") end, note = "정수 · 숨결" },
	{ cd = 13, fn = function(rec, tr, m)
		for _, p in nearPos(rec.root.Position, 60) do
			local pr = rootOf(p)
			if pr then
				circleAt(rec, pr.Position, 6, 1.4, 1.6 * m, DARKC, "dark")
			end
		end
	end, note = "정수 · 기둥" },
	{ cd = 10, fn = function(rec, tr, m) lineAt(rec, tr, 40, 4, 0.9, 1.8 * m, DARKC, nil, { stun = 0.6 }) end, note = "정수 · 돌진 베기" },
	{ cd = 14, fn = function(rec, tr, m) circleAt(rec, rec.root.Position, 16, 1.2, 1.7 * m, DARKC, "dark") end, note = "정수 · 폭발" },
	{ cd = 18, fn = function(rec, tr, m) circleAt(rec, rec.root.Position, 18, 0.8, 0.5 * m, Color3.fromRGB(80, 40, 60), nil, { fear = 1.5 }) end, note = "정수 · 포효" },
	{ cd = 15, fn = function(rec, tr, m)
		fxAll({ t = "beam", a = rec.root.Position, b = tr.Position, w = 0.4, h = 0.4, color = Color3.fromRGB(170, 40, 60), hold = 0.3, dur = 0.5 })
		for _, p in Players:GetPlayers() do
			if rootOf(p) == tr then
				CombatService.damagePlayer(p, rec.def.atk * 1.2 * m, rec.root.Position, { source = rec, magic = true, element = "dark" })
			end
		end
		setHp(rec, rec.hp + rec.def.hp * 0.03)
	end, note = "정수 · 흡혈" },
}

local function startRaid(rec, gen: number)
	local list = RAID_PATTERNS[rec.id]
	local transcend = false
	local nextTrans = math.huge
	if rec.id == "UndyingBayon" then
		local idx = { 1, 2, 3, 4, 5, 6 }
		for i = #idx, 2, -1 do
			local j = math.random(i)
			idx[i], idx[j] = idx[j], idx[i]
		end
		list = { BAYON_POOL[idx[1]], BAYON_POOL[idx[2]], BAYON_POOL[idx[3]] }
		nextTrans = os.clock() + 20
	end
	if not list then
		return
	end
	local nextAt = {}
	for i, pt in list do
		nextAt[i] = os.clock() + 4 + i * 3
	end
	while not rec.dead and generation == gen do
		task.wait(0.25)
		local now = os.clock()
		if now >= nextTrans then -- [초월](원작): 다음 정수 하나의 숨은 능력 → 1.5배(설계)
			nextTrans = now + 20
			transcend = true
			noteAt(rec.root.Position, 80, "초월")
			fxAll({ t = "burst", pos = rec.root.Position, r = 6, color = Color3.fromRGB(240, 220, 150), dur = 0.6 })
		end
		if rec.attacking then
			continue
		end
		for i, pt in list do
			if now >= nextAt[i] then
				local tr = pickTarget(rec, 70)
				if tr then
					nextAt[i] = now + pt.cd
					noteAt(rec.root.Position, 80, pt.note)
					pt.fn(rec, tr, if transcend then 1.5 else 1)
					transcend = false
					break
				end
			end
		end
	end
end

-- 벨라리오스(원작 정수 스킬 → 몬스터 패턴, 수치 설계)
local CALAMITY = { TYPHOON = Color3.fromRGB(170, 220, 240), QUAKE = Color3.fromRGB(170, 120, 70), DROUGHT = Color3.fromRGB(220, 170, 90) }
startBelarios = function(rec, gen: number)
	local now0 = os.clock()
	local nextCal, nextCrush, nextOrb, nextBreath, nextScale = now0 + 10, now0 + 6, now0 + 20, now0 + 14, math.huge
	local scaleDone = false
	while not rec.dead and generation == gen do
		task.wait(0.25)
		local now = os.clock()
		local frac = rec.hp / rec.def.hp
		if not scaleDone and frac <= 0.5 then
			scaleDone = true
			nextScale = now
		end
		if now >= nextScale then -- [탐욕의 비늘]: 푸른 비늘이 돋아 마법 피해를 더 줄이고, 줄인 만큼 물리도 버틴다
			nextScale = now + 45
			rec.greedUntil = now + 20
			noteAt(rec.root.Position, 90, "탐욕의 비늘")
			fxAll({ t = "burst", pos = rec.root.Position, r = 10, color = Color3.fromRGB(70, 150, 230), dur = 0.8 })
		end
		local who = nearPos(rec.root.Position, 80)
		if #who == 0 or rec.attacking then
			continue
		end
		if now >= nextCal then -- [재해]: 반경 안에 무작위 필드 효과(태풍·지진·가뭄)
			nextCal = now + 24
			local kinds = { "TYPHOON", "QUAKE", "DROUGHT" }
			local kind = kinds[math.random(#kinds)]
			local c = rec.root.Position
			fxAll({ t = "zone", pos = Vector3.new(c.X, groundOf(rec) + 0.3, c.Z), r = 30, color = CALAMITY[kind], hold = 10, dur = 0.4 })
			task.spawn(function()
				local hitOnce = {}
				for _ = 1, 10 do
					for _, p in nearPos(c, 30) do
						if not hitOnce[p] then
							hitOnce[p] = true
							CombatService.setCalamity(p, kind, 10)
						end
					end
					task.wait(1)
				end
			end)
		elseif now >= nextCrush then -- [파쇄]: 원거리 지정 대상 주변을 우그러뜨린다 — 회피·방어 불가 즉발, 가까우면 크게
			nextCrush = now + 9
			local p = who[math.random(#who)]
			local pr = rootOf(p)
			if pr then
				local close = flat(pr.Position, rec.root.Position) <= 18
				fxAll({ t = "burst", pos = pr.Position, r = 4, color = Color3.fromRGB(240, 210, 90), dur = 0.4 })
				CombatService.damagePlayer(p, rec.def.atk * (if close then 2.2 else 1.3), rec.root.Position, { source = rec, sure = true })
			end
		elseif now >= nextOrb then -- [용의 보주]: 반경 안 모두의 자원 소모량 12배
			nextOrb = now + 30
			noteAt(rec.root.Position, 90, "용의 보주")
			fxAll({ t = "disc", pos = rec.root.Position, r = 25, color = Color3.fromRGB(90, 150, 255), dur = 0.8 })
			for _, p in nearPos(rec.root.Position, 25) do
				CombatService.costCurse(p, 12, 6)
			end
		elseif now >= nextBreath then -- [죽음의 숨결](원작 이름, 효과 설계)
			nextBreath = now + 14
			local tr = rootOf(who[math.random(#who)])
			if tr then
				noteAt(rec.root.Position, 90, "죽음의 숨결")
				coneAt(rec, tr, 50, 30, 1.4, 2.0, Color3.fromRGB(60, 50, 80), "dark", { slow = { mult = 0.7, dur = 3 } })
			end
		end
	end
end

-- 레이드 보스 스폰(쓰러지면 한참 뒤 다시)
local raidRecs: { [any]: any } = {}
local function raidAt(land, cfg): Vector3
	if cfg.field == "CAVE" then
		local g = land.caveGrid
		return g:cellPos(math.ceil(g.cols / 2), math.ceil(g.rows / 2))
	end
	local f = if cfg.region == "ICE" then Floor7.ICE_FIELDS[cfg.field] else Floor7.FIELDS[cfg.field]
	return (if cfg.region == "ICE" then IO else DO) + f.c + cfg.at
end
local function spawnRaid(land, cfg, gen: number)
	local at = groundAt(raidAt(land, cfg))
	local rec = MonsterService.spawn(cfg.id, at, false)
	if not rec then
		return
	end
	rec.home = at
	if cfg.field == "CAVE" then
		rec.nav = land.caveNav
	else
		rec.nav = false
	end
	raidRecs[rec] = { cfg = cfg, gen = gen }
	task.spawn(startRaid, rec, gen)
end
table.insert(MonsterService.killListeners, function(rec)
	local r = raidRecs[rec]
	if r then
		raidRecs[rec] = nil
		task.delay(Floor7.RAID_RESPAWN, function()
			local land = Floor7Service.land
			if land and generation == r.gen then
				spawnRaid(land, r.cfg, r.gen)
			end
		end)
	end
end)

-- 불멸의 땅(형태만): 무덤 비석·부서진 기둥, 창백한 녹빛 안개
local function buildImmortal(folder: Instance, rng: Random, land)
	local f = folder:FindFirstChild("DarkContinent") or folder
	local I = Floor7.FIELDS.IMMORTAL
	local c = DO + I.c
	part(f, { Name = "ImmortalGround", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, I.r * 2, I.r * 2), CFrame = CFrame.new(c + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(46, 58, 50), Material = Enum.Material.Ground, CanCollide = false, CanQuery = false })
	for _ = 1, 40 do
		local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(8, I.r - 6)
		local p = c + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		if rng:NextNumber() < 0.7 then
			part(f, { Name = "Grave", Size = Vector3.new(2.6, rng:NextNumber(3, 5), 0.8), CFrame = CFrame.new(p + Vector3.new(0, 1.6, 0)) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 3), rng:NextNumber(-0.15, 0.15)), Color = Color3.fromRGB(96, 104, 98), Material = Enum.Material.Slate })
		else
			part(f, { Name = "BrokenPillar", Size = Vector3.new(4, rng:NextNumber(6, 16), 4), CFrame = CFrame.new(p + Vector3.new(0, 4, 0)) * CFrame.Angles(rng:NextNumber(-0.25, 0.25), 0, rng:NextNumber(-0.25, 0.25)), Color = Color3.fromRGB(110, 116, 108), Material = Enum.Material.Cobblestone })
		end
	end
	land.immortal = c
end

local function populateRaids(land, gen: number)
	for _, cfg in Floor7.RAIDS do
		spawnRaid(land, cfg, gen)
	end
	local I = Floor7.FIELDS.IMMORTAL
	local spots = {}
	for _ = 1, Floor7.IMMORTAL_SPOTS do
		local a, d = land.rng:NextNumber(0, math.pi * 2), land.rng:NextNumber(30, I.r - 20)
		table.insert(spots, land.immortal + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d))
	end
	packLoop(land, Floor7.IMMORTAL_PACKS, spots, gen, { noNav = true })
end
Floor7Service.respawnRaids = function() -- 디버그: 살아 있지 않은 레이드 보스를 바로 다시
	local land = Floor7Service.land
	if not land then
		return 0
	end
	local alive = {}
	for _, r in raidRecs do
		alive[r.cfg.id] = true
	end
	local n = 0
	for _, cfg in Floor7.RAIDS do
		if not alive[cfg.id] then
			spawnRaid(land, cfg, generation)
			n += 1
		end
	end
	return n
end

---------------------------------------------------------------- 회색 벌판 웨이브(틈새에서 기어오른다)
local function playersIn(field: string): { Player }
	local list = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Floor7Field") == field then
			table.insert(list, p)
		end
	end
	return list
end

local function greyLoop(land, gen: number)
	while generation == gen do
		task.wait(2)
		if #playersIn("GREY") > 0 then
			local function say(text: string, shake: boolean)
				for _, p in playersIn("GREY") do
					Remotes.CombatEvent:FireClient(p, { t = "note", text = text })
					if shake then
						Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.35, dur = 1.4 })
					end
				end
			end
			say("땅이 갈라진다", true)
			task.wait(3)
			for i, wave in Floor7.GREY_WAVES do
				if generation ~= gen or #playersIn("GREY") == 0 then
					break
				end
				local state = { alive = 0 }
				local who = playersIn("GREY")
				for id, n in wave do
					for _ = 1, n do
						-- 플레이어 가까운 틈에서 기어오른다
						local p = who[math.random(#who)]
						local r = rootOf(p)
						local best, bd = land.cracks[1], math.huge
						for _, c in land.cracks do
							local d = if r then flat(c, r.Position) else 0
							if d < bd and d > 18 then
								best, bd = c, d
							end
						end
						local rec = MonsterService.spawn(id, groundAt(best + Vector3.new(math.random(-5, 5), 0, math.random(-5, 5))), false)
						if rec then
							rec.nav = false
							rec.greyWave = state
							rec.target = p
							state.alive += 1
						end
					end
				end
				say(string.format("%d번째 무리", i), false)
				local t0 = os.clock()
				while generation == gen and state.alive > Floor7.GREY_NEXT_LEFT and os.clock() - t0 < Floor7.GREY_NEXT and #playersIn("GREY") > 0 do
					task.wait(1)
				end
			end
			-- 바이테리온(원작: 회색 벌판에서만 가끔 출현하는 희귀 몹)
			local rare = Floor7.GREY_RARE
			if generation == gen and #playersIn("GREY") > 0 and math.random() < rare.chance then
				local c = land.cracks[math.random(#land.cracks)]
				local rec = MonsterService.spawn(rare.id, groundAt(c), false)
				if rec then
					rec.nav = false
					say("바이테리온", true)
				end
			end
			task.wait(Floor7.GREY_REST)
		end
	end
end

---------------------------------------------------------------- 만들기
function Floor7Service.generate(seed: number?)
	generation += 1
	local gen = generation
	local s = seed or (os.time() + math.random(1, 100000))
	local rng = Random.new(s)
	local old = Workspace:FindFirstChild("Floor7")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Floor7"
	local land = { folder = folder, rng = rng, start = {} }
	buildDark(folder, rng, land)
	buildImmortal(folder, rng, land)
	buildIce(folder, rng, land)
	folder.Parent = Workspace
	Floor7Service.land = land
	table.clear(raidRecs)
	populate(land, gen)
	populateRaids(land, gen)
	task.spawn(greyLoop, land, gen)
	local parts = 0
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	print(string.format("[Floor7] 생성 완료 seed=%d, 부품 %d", s, parts))
	return land
end

-- 6층에서 들어올 때: region = "DARK"(항로의 끝 포탈) · "ICE"(그랜드록 동쪽 빙해)
function Floor7Service.enter(player: Player, region: string?): boolean
	local land = Floor7Service.land
	if not land or not player.Character then
		return false
	end
	region = if region == "ICE" then "ICE" else "DARK"
	if state[player] then
		state[player].field = nil -- 진행 띠 이름을 다시 쓰게
	end
	teleport(player, land.start[region])
	if not DungeonRun.inRun(player) then
		DungeonRun.start(player)
	end
	DungeonRun.setFloor(player, 7, region)
	return true
end

-- 디버그: 필드 자리
function Floor7Service.fieldSpot(field: string): CFrame?
	local land = Floor7Service.land
	if not land then
		return nil
	end
	if field == "NEST" or field == "GREY" or field == "DRAGON" or field == "PANTELION" or field == "ESTUARY" or field == "CANYON" or field == "IMMORTAL" then
		local c = DO + Floor7.FIELDS[field].c
		if field == "DRAGON" then
			c += Vector3.new(0, 0, 90)
		end
		return CFrame.new(c + Vector3.new(0, 6, 0))
	elseif field == "CAVE" then
		local g = land.caveGrid
		return CFrame.new(g:cellPos(math.ceil(g.cols / 2), g.rows) + Vector3.new(0, 4, 30))
	elseif field == "EYE" then
		local ec = IO + Floor7.ICE_FIELDS.EYE.c
		return CFrame.new(ec + Vector3.new(0, 5, Floor7.EYE_SHAPE.r + 30))
	elseif field == "BOTTOM" then
		return CFrame.new(land.eyeBottom + Vector3.new(8, 5, 0))
	elseif field == "PLAIN" or field == "ICE" then
		return land.start.ICE
	end
	return land.start.DARK
end

---------------------------------------------------------------- 필드 효과
-- [원귀의 협곡] 모든 치유·재생 비활성(원작) / [아이스록] 냉기 내성 −100(원작) / [빙하의 눈] 자연 재생 역적용(원작)
local eyeDrain: { [Player]: number } = {}
table.insert(CombatService.statOverrides, function(player: Player, s)
	local field = player:GetAttribute("Floor7Field")
	eyeDrain[player] = nil
	if field == "CANYON" then
		s.restoreMult = 0
		s.regenCombat = 0
		s.regenIdle = 0
	elseif field == "IMMORTAL" then -- [기회박탈](원작): 모든 치유·회복 효과가 반대로 — 회복은 피해로, 자연 재생은 깎임으로
		s.restoreMult = -math.max(0.2, s.restoreMult or 1)
		eyeDrain[player] = math.max(0, s.regenCombat or 0) + (s.maxHp or 100) * Floor7.IMMORTAL_DRAIN
		s.regenCombat = 0
		s.regenIdle = 0
	elseif Floor7.isIce(field) then
		local t = s.totals or {}
		local r = (t.res_frost or 0) + (t.resAll or 0) + Floor7.FROST_RES
		s.elemRes.frost = if r >= 0 then math.min(0.8, r / (r + 100)) else math.max(-0.5, r / 100)
		if field == "EYE" then
			eyeDrain[player] = math.max(0, s.regenCombat or 0) + (s.maxHp or 100) * Floor7.EYE_DRAIN
			s.regenCombat = 0
			s.regenIdle = 0
		end
	end
end)

local FIELD_NOTE = { CANYON = "치유·재생 봉인", PLAIN = "냉기 내성 −100", EYE = "자연 재생 역적용", IMMORTAL = "불멸의 속삭임 · 기회박탈" }

-- [기회박탈]('카운트 다운' 제거, 원작): 불멸의 땅에선 쓰러져 기다리는 시간 없이 바로 죽는다
-- [불멸의 속삭임](원작: 죽으면 언데드로 되살아나 팀킬) → 그 자리에 「되살아난 탐험가」가 일어나 남은 사람을 노린다(설계)
DungeonRun.instantDeath = function(player: Player): boolean
	if player:GetAttribute("Floor7Field") ~= "IMMORTAL" then
		return false
	end
	local r = rootOf(player)
	if r then
		local at = r.Position
		task.delay(1.5, function()
			local rec = MonsterService.spawn("RisenExplorer", at, false)
			if rec then
				rec.nav = false
				rec.model:SetAttribute("DisplayName", player.DisplayName .. "의 망령")
				fxAll({ t = "burst", pos = at, r = 5, color = Color3.fromRGB(120, 200, 140), dur = 0.6 })
			end
		end)
	end
	return true
end

-- 아리베오나 강어귀: 몇 없는 안전지대(원작) — 몬스터가 들어와 치지 않는다
table.insert(MonsterService.safeChecks, function(pos: Vector3): boolean
	return Floor7.regionAt(pos) == "DARK" and Floor7.fieldAt(pos) == "ESTUARY"
end)

local function tick(dt: number)
	local land = Floor7Service.land
	if not land then
		return
	end
	local wake = false
	for _, player in Players:GetPlayers() do
		local st = state[player]
		if not st then
			st = { field = nil }
			state[player] = st
		end
		local r = rootOf(player)
		local field = if r then Floor7.fieldAt(r.Position) else nil
		if field ~= st.field then
			local was = st.field
			st.field = field
			player:SetAttribute("Floor7Field", field)
			if field and DungeonRun.inRun(player) then
				player:SetAttribute("RunFloorName", Floor7.runName(field))
			end
			local note = FIELD_NOTE[field]
			if note and not (Floor7.isIce(field) and Floor7.isIce(was) and field ~= "EYE") then
				Remotes.CombatEvent:FireClient(player, { t = "note", text = note })
			end
			if field ~= was then
				pcall(CombatService.refreshStats, player, false)
			end
		end
		if field == "PANTELION" then
			wake = true
		end
		-- 용의 심처 거대한 용의 두개골: 신화적인 발견(12-10 사용자 선택 3/5 자리 — 발견 순서대로 n/5)
		if field == "NEST" and r and land.dragonSkull and not st.mythDragon and flat(r.Position, land.dragonSkull) <= SKULL_SEE then
			st.mythDragon = true
			local ok, AS = pcall(require, script.Parent.AchievementService)
			if ok then
				pcall(AS.myth, player, "dragon")
			end
		end
		-- 빙하의 눈: 자연 재생 대신 깎인다
		local drain = eyeDrain[player]
		if (field == "EYE" or field == "IMMORTAL") and drain and drain > 0 then
			local hum = humOf(player)
			if hum and hum.Health > 1 then
				CombatService.loseHp(player, hum, math.min(drain * dt, hum.Health - 1))
			end
		end
		-- 바닥 아래로 떨어지면 지역 시작점으로
		if r and field and r.Position.Y < (if Floor7.isIce(field) then IO.Y - Floor7.EYE_SHAPE.depth - 60 else DO.Y - 60) then
			teleport(player, if Floor7.isIce(field) then land.start.ICE else land.start.DARK)
		end
	end
	-- 판텔리온: 침입자를 감지하면 잠들어 있던 기계들이 뛰쳐나온다(원작)
	if wake then
		local inside = playersIn("PANTELION")
		for _, rec in MonsterService.active do
			if rec.pantelion and rec.dormant and not rec.dead then
				rec.dormant = nil
				local best, bd = nil, math.huge
				for _, p in inside do
					local pr = rootOf(p)
					if pr then
						local d = flat(pr.Position, rec.root.Position)
						if d < bd then
							best, bd = p, d
						end
					end
				end
				rec.target = best
			end
		end
	end
end

-- 디버그(/f7info): 지금 필드 효과가 들어갔는지
function Floor7Service.debugInfo(player: Player): string
	local st = CombatService.statsOf and CombatService.statsOf(player)
	return string.format("필드 %s · 깎임 %.2f/초 · 회복 배수 %s · 재생 %s · 냉기 감소율 %s", tostring(player:GetAttribute("Floor7Field")), eyeDrain[player] or 0,
		tostring(st and st.restoreMult), tostring(st and st.regenCombat), tostring(st and st.elemRes and st.elemRes.frost))
end

function Floor7Service.start()
	MonsterService.raidRadius = Floor7.RAID_RADIUS
	Floor7Service.generate()
	task.spawn(function()
		while true do
			task.wait(0.5)
			local ok, err = pcall(tick, 0.5)
			if not ok then
				warn("[Floor7] 오류:", err)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		state[p] = nil
		eyeDrain[p] = nil
	end)
end

return Floor7Service
