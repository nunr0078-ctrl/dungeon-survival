-- 5층 히든 필드 「불의 거울」 (원작 근거·설계 구분은 Config/Floor5.luau 머리말)
--   원작: 밀라로든 등짝의 거울에 마력을 넣으면 가는 이면세계. 오픈 월드, 스타트 포인트는 드넓은 황야.
--     [이면세계]: 마석 드롭률 대폭·정수 드롭률 소폭 증가 / 나침반이 듣지 않는다 / 몬스터 리젠에 하루
--     불타는 나무 숲 · 불에 그을린 벽돌집과 일기장 · 지하실의 불의 보주 · 숲 사이 거대한 비석
--   설계: 지형 배치·크기, 일기장 글(우리 말), 불의 보주 업적 보상(화염 내성 +10), 리젠 15분, 몬스터 배치·수치
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor5 = require(ReplicatedStorage.Shared.Config.Floor5)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MonsterService = require(script.Parent.MonsterService)
local SpawnPool = require(script.Parent.SpawnPool)
local AchievementService = require(script.Parent.AchievementService)
local DungeonRun = require(script.Parent.DungeonRunService)
local Gen = require(script.Parent.Floor5Generator)

local Mirror = {}
local F5 = nil :: any -- Floor5Service
local field = nil :: any -- 지금 만들어진 불의 거울
local generation = 0
local terrain = Workspace.Terrain
local part = Gen.part

local M = Floor5.MIRROR
local DIARY = {
	"…불이 멎지 않는다. 나무도, 집도, 하늘도 탄다. 그런데 아무것도 재가 되지 않는다.",
	"거울 너머로 건너온 지 며칠째인지 모르겠다. 해가 지지 않으니 날을 셀 수가 없다.",
	"숲의 짐승들이 집 둘레를 돈다. 문을 걸어 잠그고, 보주는 지하에 숨겼다. 저것들이 노리는 건 그거다.",
	"혹시 누가 이걸 읽는다면 — 보주를 가져가라. 나는 이제 거울로 돌아갈 힘이 없다.",
}

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

-- 불타는 나무(원작: 불타는 나무 숲). Fire 효과는 몇 그루에만(성능)
local function burningTree(parent: Instance, at: Vector3, rng: Random, fire: boolean)
	local h = rng:NextNumber(14, 24)
	local trunk = part(parent, {
		Name = "Trunk", Size = Vector3.new(1.8, h, 1.8), CFrame = CFrame.new(at + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), rng:NextNumber(-0.08, 0.08)),
		Color = Color3.fromRGB(34, 26, 24), Material = Enum.Material.Wood,
	})
	local crown = part(parent, {
		Name = "Crown", Shape = Enum.PartType.Ball, Size = Vector3.new(9, 8, 9) * rng:NextNumber(0.8, 1.2), CFrame = CFrame.new(at + Vector3.new(0, h + 2, 0)),
		Color = Color3.fromRGB(200, 70, 24), Material = Enum.Material.Neon, Transparency = 0.25, CanCollide = false, CanQuery = false,
	})
	if fire then
		local f = Instance.new("Fire")
		f.Size = 9
		f.Heat = 12
		f.Color = Color3.fromRGB(255, 110, 40)
		f.SecondaryColor = Color3.fromRGB(255, 200, 90)
		f.Parent = crown
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 120, 50)
		l.Range = 28
		l.Brightness = 1.2
		l.Shadows = false
		l.Parent = crown
	end
	local _ = trunk
end

-- 불에 그을린 벽돌집(원작) + 지하실(불의 보주). 돌려주는 값: 지하실 바닥 자리, 문 자리
local function burntHouse(parent: Instance, at: Vector3)
	local model = Instance.new("Model")
	model.Name = "BurntHouse"
	local brick = Color3.fromRGB(70, 44, 36)
	local base = CFrame.new(at)
	local function wall(name, size, off)
		part(model, { Name = name, Size = size, CFrame = base * off, Color = brick, Material = Enum.Material.Brick })
	end
	part(model, { Name = "Floor", Size = Vector3.new(26, 0.8, 22), CFrame = base * CFrame.new(0, 0.4, 0), Color = Color3.fromRGB(46, 34, 30), Material = Enum.Material.WoodPlanks })
	wall("WallBack", Vector3.new(26, 12, 1.2), CFrame.new(0, 6, -11))
	wall("WallL", Vector3.new(1.2, 12, 22), CFrame.new(-13, 6, 0))
	wall("WallR", Vector3.new(1.2, 9, 22), CFrame.new(13, 4.5, 0)) -- 무너진 쪽
	wall("WallFrontL", Vector3.new(9.5, 12, 1.2), CFrame.new(-8.25, 6, 11))
	wall("WallFrontR", Vector3.new(9.5, 12, 1.2), CFrame.new(8.25, 6, 11))
	wall("Lintel", Vector3.new(7, 3, 1.2), CFrame.new(0, 10.5, 11))
	part(model, { Name = "Beam", Size = Vector3.new(28, 1, 1), CFrame = base * CFrame.new(0, 12.5, 0) * CFrame.Angles(0, 0, 0.12), Color = Color3.fromRGB(24, 18, 16), Material = Enum.Material.Wood })
	local tbl = part(model, { Name = "Table", Size = Vector3.new(5, 0.4, 3), CFrame = base * CFrame.new(-7, 3.2, -6), Color = Color3.fromRGB(60, 42, 32), Material = Enum.Material.Wood })
	part(model, { Name = "TableLeg", Size = Vector3.new(4.6, 2.8, 2.6), CFrame = base * CFrame.new(-7, 1.6, -6), Color = Color3.fromRGB(50, 36, 28), Material = Enum.Material.Wood, Transparency = 0 })
	local diary = part(model, { Name = "Diary", Size = Vector3.new(1.4, 0.3, 1.0), CFrame = tbl.CFrame * CFrame.new(0, 0.35, 0) * CFrame.Angles(0, 0.3, 0), Color = Color3.fromRGB(120, 80, 50), Material = Enum.Material.Fabric })
	local hatch = part(model, { Name = "Hatch", Size = Vector3.new(4, 0.3, 4), CFrame = base * CFrame.new(7, 0.9, -5), Color = Color3.fromRGB(56, 40, 30), Material = Enum.Material.WoodPlanks })
	local ember = part(model, { Name = "Ember", Size = Vector3.new(2, 0.5, 2), CFrame = base * CFrame.new(10, 1, 6), Color = Color3.fromRGB(255, 110, 40), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 130, 60)
	l.Range = 22
	l.Brightness = 1.2
	l.Shadows = false
	l.Parent = ember
	-- 지하실: 땅속 방(지형 아래 따로 둔 방 — 문으로 오간다)
	local cellar = base * CFrame.new(0, -40, 0)
	local stone = Color3.fromRGB(40, 32, 30)
	part(model, { Name = "CellarFloor", Size = Vector3.new(20, 1, 20), CFrame = cellar * CFrame.new(0, -0.5, 0), Color = stone, Material = Enum.Material.Slate })
	part(model, { Name = "CellarRoof", Size = Vector3.new(20, 1, 20), CFrame = cellar * CFrame.new(0, 12.5, 0), Color = stone, Material = Enum.Material.Slate })
	for _, w in { { Vector3.new(20, 12, 1), CFrame.new(0, 6, -10) }, { Vector3.new(20, 12, 1), CFrame.new(0, 6, 10) }, { Vector3.new(1, 12, 20), CFrame.new(-10, 6, 0) }, { Vector3.new(1, 12, 20), CFrame.new(10, 6, 0) } } do
		part(model, { Name = "CellarWall", Size = w[1], CFrame = cellar * w[2], Color = stone, Material = Enum.Material.Brick })
	end
	local pedestal = part(model, { Name = "Pedestal", Size = Vector3.new(3, 3, 3), CFrame = cellar * CFrame.new(0, 1.5, -5), Color = Color3.fromRGB(60, 50, 46), Material = Enum.Material.Slate })
	local orb = part(model, {
		Name = "FireOrb", Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.2, 2.2), CFrame = cellar * CFrame.new(0, 4.2, -5),
		Color = Color3.fromRGB(255, 120, 40), Material = Enum.Material.Neon, CanCollide = false,
	})
	local ol = Instance.new("PointLight")
	ol.Color = Color3.fromRGB(255, 130, 50)
	ol.Range = 24
	ol.Brightness = 2
	ol.Shadows = false
	ol.Parent = orb
	local up = part(model, { Name = "Ladder", Size = Vector3.new(3, 9, 0.5), CFrame = cellar * CFrame.new(6, 4.5, 9.2), Color = Color3.fromRGB(80, 60, 40), Material = Enum.Material.Wood })
	local _ = pedestal
	model.Parent = parent
	return {
		diary = diary, hatch = hatch, orb = orb, up = up,
		cellarIn = (cellar * CFrame.new(5, 3.5, 6)) * CFrame.Angles(0, math.pi, 0),
		houseIn = (base * CFrame.new(7, 3.5, -1)),
	}
end

---------------------------------------------------------------- 몬스터
local PACKS = { -- 12-10 사용자: 1/3 수준으로(무리 12 → 7, 크기 줄임)
	{ Gremlin = { 2, 3 } },
	{ ChaosBug = { 1, 2 }, Gremlin = { 0, 1 } },
	{ FlameWolf = { 2, 3 } },
	{ HeadHunter = { 1, 2 }, Gremlin = { 0, 1 } },
	{ DoomSprite = { 1, 2 } },
	{ Salamander = { 1, 1 }, ChaosBug = { 0, 1 } },
	{ Redwood = { 1, 1 } },
}

local function mark(recs)
	for _, rec in recs do
		rec.lootMult = { manastone = M.MANASTONE_MULT, essence = M.ESSENCE_MULT } -- [이면세계](원작)
	end
end

local function spawnPack(f, spot: Vector3, gen: number, pool, index: number)
	local rng = f.rng
	local comp = PACKS[rng:NextInteger(1, #PACKS)]
	local entries = {}
	for id, range in comp do
		for _ = 1, rng:NextInteger(range[1], range[2]) do
			local a = rng:NextNumber(0, math.pi * 2)
			table.insert(entries, { id = id, pos = f.groundAt(spot + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(1, 7)) })
		end
	end
	local group = MonsterService.spawnMixed(entries, function()
		task.delay(Workspace:GetAttribute("MirrorRespawn") or M.RESPAWN, function()
			if generation == gen and field == f then
				local s2, i2 = pool:move(index) -- 12-23 비어 있는 다른 자리에서
				spawnPack(f, s2, gen, pool, i2)
			end
		end)
	end, { noNav = true })
	mark(group.members)
	table.insert(f.groups, group)
end

---------------------------------------------------------------- 만들기 · 들어가기 · 나가기
local function build(seed: number)
	generation += 1
	local gen = generation
	if field then
		for _, g in field.groups do
			for _, rec in g.members do
				if not rec.dead then
					MonsterService.remove(rec)
				end
			end
		end
		field.folder:Destroy()
	end
	local rng = Random.new(seed)
	local O = M.ORIGIN
	local size = M.HALF * 2
	local folder = Instance.new("Folder")
	folder.Name = "Floor5Mirror"
	-- 땅: 그을린 황야(5층 바닥과 같은 갈라진 용암 재질)
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, 40, 0)), Vector3.new(size + 40, 100, size + 40), Enum.Material.Air)
	terrain:FillBlock(CFrame.new(O + Vector3.new(0, -8, 0)), Vector3.new(size + 40, 16, size + 40), Enum.Material.CrackedLava)
	-- 가장자리: 낮은 불벽(넘어가지 못하게)
	for _, e in { { Vector3.new(size + 40, 30, 8), Vector3.new(0, 15, -M.HALF - 16) }, { Vector3.new(size + 40, 30, 8), Vector3.new(0, 15, M.HALF + 16) },
		{ Vector3.new(8, 30, size + 40), Vector3.new(-M.HALF - 16, 15, 0) }, { Vector3.new(8, 30, size + 40), Vector3.new(M.HALF + 16, 15, 0) } } do
		part(folder, { Name = "Edge", Size = e[1], CFrame = CFrame.new(O + e[2]), Color = Color3.fromRGB(255, 90, 30), Material = Enum.Material.Neon, Transparency = 0.55, CanQuery = false })
	end
	-- 언덕 몇
	for _ = 1, 10 do
		local p = O + Vector3.new(rng:NextNumber(-M.HALF + 30, M.HALF - 30), -6, rng:NextNumber(-M.HALF + 30, M.HALF - 30))
		terrain:FillBall(p, rng:NextNumber(12, 22), Enum.Material.CrackedLava)
	end
	task.wait()
	local groundParams = RaycastParams.new()
	groundParams.FilterType = Enum.RaycastFilterType.Include
	groundParams.FilterDescendantsInstances = { terrain }
	local function groundAt(p: Vector3): Vector3
		local hit = Workspace:Raycast(Vector3.new(p.X, O.Y + 40, p.Z), Vector3.new(0, -80, 0), groundParams)
		return if hit then hit.Position else Vector3.new(p.X, O.Y, p.Z)
	end
	-- 숲: 북쪽 2/3(스타트 포인트 황야는 남쪽)
	local trees = Instance.new("Folder")
	trees.Name = "Trees"
	trees.Parent = folder
	local houseAt = groundAt(O + Vector3.new(-40, 0, -110))
	local steleAt = groundAt(O + Vector3.new(160, 0, -170))
	local fires = 0
	for _ = 1, 150 do
		local p = O + Vector3.new(rng:NextNumber(-M.HALF + 12, M.HALF - 12), 0, rng:NextNumber(-M.HALF + 12, M.HALF * 0.35))
		if (Vector3.new(p.X, 0, p.Z) - Vector3.new(houseAt.X, 0, houseAt.Z)).Magnitude > 26 and (Vector3.new(p.X, 0, p.Z) - Vector3.new(steleAt.X, 0, steleAt.Z)).Magnitude > 20 then
			local fire = fires < 14 and rng:NextNumber() < 0.12
			if fire then
				fires += 1
			end
			burningTree(trees, groundAt(p), rng, fire)
		end
	end
	-- 벽돌집 + 지하실
	local house = burntHouse(folder, houseAt)
	-- 숲 사이 거대한 비석(원작)
	local stele = part(folder, { Name = "GiantStele", Size = Vector3.new(14, 34, 4), CFrame = CFrame.new(steleAt + Vector3.new(0, 16, 0)) * CFrame.Angles(0, 0.4, 0.04), Color = Color3.fromRGB(40, 32, 30), Material = Enum.Material.Slate })
	local glyph = part(folder, { Name = "Glyph", Size = Vector3.new(9, 24, 0.2), CFrame = stele.CFrame * CFrame.new(0, 2, -2.1), Color = Color3.fromRGB(255, 120, 50), Material = Enum.Material.Neon, Transparency = 0.4, CanCollide = false, CanQuery = false })
	local _ = glyph
	-- 스타트 포인트(황야) + 돌아가는 거울
	local startAt = groundAt(O + Vector3.new(0, 0, M.HALF - 50))
	local back = part(folder, { Name = "ReturnMirror", Size = Vector3.new(7, 12, 0.6), CFrame = CFrame.lookAt(startAt + Vector3.new(0, 6, 8), startAt + Vector3.new(0, 6, 20)), Color = Color3.fromRGB(255, 150, 110), Material = Enum.Material.Glass, Reflectance = 0.6 })
	local bl = Instance.new("PointLight")
	bl.Color = Color3.fromRGB(255, 140, 100)
	bl.Range = 20
	bl.Brightness = 1.2
	bl.Shadows = false
	bl.Parent = back
	folder.Parent = Workspace

	local f = {
		folder = folder, rng = rng, groundAt = groundAt, groups = {}, house = house,
		start = CFrame.lookAt(startAt + Vector3.new(0, 3.5, -6), startAt + Vector3.new(0, 3.5, -30)), -- 숲 쪽(북)을 본다
		orbTaken = {} :: { [number]: boolean },
	}
	field = f

	-- 읽기·문·보주·돌아가기
	local pr = F5.prompt(house.diary, "읽기", "그을린 일기장", 0)
	pr.Triggered:Connect(function(player)
		local text = table.concat(DIARY, "\n\n")
		Remotes.RunEvent:FireClient(player, { t = "read", name = "그을린 일기장", title = "불의 거울", text = text })
	end)
	local down = F5.prompt(house.hatch, "내려가기", "지하실", 0.4)
	down.Triggered:Connect(function(player)
		F5.teleport(player, house.cellarIn)
	end)
	local up = F5.prompt(house.up, "올라가기", "벽돌집", 0.3)
	up.Triggered:Connect(function(player)
		F5.teleport(player, house.houseIn)
	end)
	local orbPr = F5.prompt(house.orb, "손에 쥐기", "불의 보주", 1)
	orbPr.Triggered:Connect(function(player)
		if f.orbTaken[player.UserId] then
			return
		end
		f.orbTaken[player.UserId] = true -- 이번 거울에서 한 사람 한 번
		Remotes.CombatEvent:FireClient(player, { t = "burst", pos = house.orb.Position, r = 4, color = Color3.fromRGB(255, 130, 50), dur = 0.6 })
		AchievementService.unlock(player, "fireOrb")
	end)
	local backPr = F5.prompt(back, "돌아가기", "5층 · 대마경", 0.5)
	backPr.Triggered:Connect(function(player)
		Mirror.leave(player)
	end)
	DungeonRun.addWaitPrompt(back)

	-- 몬스터: 숲 곳곳(남쪽 황야는 비워 둔다)
	local spots = {}
	for _ = 1, 7 do
		local p = O + Vector3.new(rng:NextNumber(-M.HALF + 30, M.HALF - 30), 0, rng:NextNumber(-M.HALF + 30, M.HALF * 0.3))
		table.insert(spots, groundAt(p))
	end
	local pool = SpawnPool.new(spots)
	pool:fill(function(sp, i)
		spawnPack(f, sp, gen, pool, i)
	end)
	-- 베르타스(원작 희귀종: 클랜도 1년에 한 번 볼까 말까): 거대한 비석 곁에 드물게
	if rng:NextNumber() < (Workspace:GetAttribute("BertasChance") or M.BERTAS_CHANCE) then
		local rec = MonsterService.spawn("Bertas", groundAt(steleAt + Vector3.new(0, 0, 24)), false)
		if rec then
			rec.nav = false
			mark({ rec })
			table.insert(f.groups, { members = { rec } })
		end
	end
	local parts = 0
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	print(string.format("[Floor5Mirror] 생성 seed=%d, 부품 %d, 불 효과 %d", seed, parts, fires))
	return f
end

-- 거울에 마력을 넣은 사람들(곁에 있던 사람 포함)을 불의 거울로
function Mirror.enter(players: { Player })
	if not field then
		build(os.time() + math.random(1, 100000))
	end
	for i, p in players do
		local off = (i - (#players + 1) / 2) * 3.5
		F5.teleport(p, field.start * CFrame.new(off, 0, 0))
	end
end

function Mirror.leave(player: Player)
	local land = F5.land
	if land then
		F5.teleport(player, land.start)
	end
end

function Mirror.regen(seed: number?)
	return build(seed or (os.time() + math.random(1, 100000)))
end

function Mirror.init(Floor5Service)
	F5 = Floor5Service
	Floor5Service.mirror = Mirror
	-- 원작: 몬스터 리젠에 하루 → 15분(설계). 미리 만들어 둔다(처음 들어올 때 멈칫하지 않게)
	task.defer(function()
		build(os.time() + math.random(1, 100000))
	end)
	-- 사람이 아무도 없을 때 가끔 새로 만든다(나무·보주·베르타스 다시 굴림)
	task.spawn(function()
		while true do
			task.wait(M.RESPAWN)
			local anyone = false
			for _, p in Players:GetPlayers() do
				local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if r and Floor5.inMirror(r.Position) then
					anyone = true
				end
			end
			if not anyone then
				pcall(build, os.time() + math.random(1, 100000))
			end
		end
	end)
	local _ = notify
end

return Mirror
