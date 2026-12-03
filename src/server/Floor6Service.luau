-- 6층 대해 (원작 근거·설계 구분은 Config/Floor6.luau 머리말) — 12-03 형태만(지형·효과·부품은 나중에 다시)
--   5층 6층 포탈 → 시작의 섬 라이미아(백색 모래사장, 에메랄드빛 바다, 진짜 하늘)
--   부두에서 출항 → 섬 고르기(배를 타고 바다를 건너는 짧은 항해). 7층 항로는 무풍지대: 마석 추진(빨리) 또는 노 젓기(느리게)
--   파루네 섬: 크룽비 등 배회 무리 + 파도의 비석으로 웨이브 시작(바닷길이 파도로 막힘, 세 웨이브, 웨이브마다 4등급 중간보스)
--   항로의 끝: 7층 포탈(암흑대륙) / 그랜드록 동쪽 빙해 → 7층 아이스록(원작: 그랜드록을 넘어 닿는다)
-- 플레이어 속성(클라이언트가 씀): Floor6Island(RAIMIA·PARUNE·GATE·SEA)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor6 = require(ReplicatedStorage.Shared.Config.Floor6)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MonsterService = require(script.Parent.MonsterService)
local PlayerData = require(script.Parent.PlayerData)
local DungeonRun = require(script.Parent.DungeonRunService)
local Gen5 = require(script.Parent.Floor5Generator)

local Floor6Service = {}
Floor6Service.land = nil :: any
Floor6Service.hidden = nil :: any -- Floor6Hidden: 그랜드록 붉은 바위섬 → 지저섬 → 아틀란테
Floor6Service.onSeventh = nil :: ((Player, string?) -> boolean)? -- 7층(Floor7Service): "DARK" 암흑대륙 · "ICE" 아이스록
local generation = 0
local part = Gen5.part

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
Floor6Service.prompt = prompt

local function teleport(player: Player, cf: CFrame)
	local ch = player.Character
	if not ch then
		return
	end
	pcall(player.RequestStreamAroundAsync, player, cf.Position, 3)
	ch:PivotTo(cf)
	Remotes.RunEvent:FireClient(player, { t = "face", look = cf.LookVector })
end
Floor6Service.teleport = teleport

---------------------------------------------------------------- 형태: 바다·섬·부두·배
local SAND = Color3.fromRGB(236, 230, 210) -- 백색에 가까운 모래(원작)
local SEA = Color3.fromRGB(40, 170, 150) -- 에메랄드빛 바다(원작)

local function islandCenter(id: string): Vector3
	return Floor6.ORIGIN + Floor6.ISLANDS[id].pos
end

local function boatModel(parent: Instance, cf: CFrame, label: string): Model
	local m = Instance.new("Model")
	m.Name = "Boat"
	local wood = Color3.fromRGB(120, 86, 56)
	local hull = part(m, { Name = "Hull", Size = Vector3.new(8, 2.4, 18), CFrame = cf * CFrame.new(0, 1.2, 0), Color = wood, Material = Enum.Material.WoodPlanks })
	part(m, { Name = "Bow", Size = Vector3.new(5.6, 2.4, 5.6), CFrame = cf * CFrame.new(0, 1.2, -10) * CFrame.Angles(0, math.rad(45), 0), Color = wood, Material = Enum.Material.WoodPlanks })
	part(m, { Name = "Mast", Size = Vector3.new(0.8, 16, 0.8), CFrame = cf * CFrame.new(0, 10, -1), Color = Color3.fromRGB(90, 66, 44), Material = Enum.Material.Wood })
	part(m, { Name = "Sail", Size = Vector3.new(9, 9, 0.2), CFrame = cf * CFrame.new(0, 11, -1.4), Color = Color3.fromRGB(236, 230, 214), Material = Enum.Material.Fabric, CanCollide = false })
	m.PrimaryPart = hull
	m.Parent = parent
	local _ = label
	return m
end

local function buildIsland(folder: Instance, id: string, rng: Random)
	local isl = Floor6.ISLANDS[id]
	local c = islandCenter(id)
	local f = Instance.new("Folder")
	f.Name = id
	f.Parent = folder
	-- 모래 원판 + 안쪽 풀숲(파루네). 그랜드록은 바위섬·화산섬·암초(원작)
	part(f, { Name = "Beach", Shape = Enum.PartType.Cylinder, Size = Vector3.new(6, isl.r * 2, isl.r * 2), CFrame = CFrame.new(c + Vector3.new(0, -1, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = if isl.rocky then Color3.fromRGB(70, 64, 62) else SAND, Material = if isl.rocky then Enum.Material.Slate else Enum.Material.Sand })
	if isl.rocky then
		for _ = 1, 14 do
			local a = rng:NextNumber(0, math.pi * 2)
			local d = rng:NextNumber(30, isl.r - 20)
			local h = rng:NextNumber(14, 44)
			part(f, { Name = "Crag", Size = Vector3.new(rng:NextNumber(10, 22), h, rng:NextNumber(10, 22)), CFrame = CFrame.new(c + Vector3.new(math.cos(a) * d, h / 2, math.sin(a) * d)) * CFrame.Angles(0, rng:NextNumber(0, 3), rng:NextNumber(-0.2, 0.2)), Color = Color3.fromRGB(56, 50, 48), Material = Enum.Material.Slate })
		end
	elseif id ~= "GATE" then
		part(f, { Name = "Inland", Shape = Enum.PartType.Cylinder, Size = Vector3.new(6, isl.r * 1.4, isl.r * 1.4), CFrame = CFrame.new(c + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(110, 150, 80), Material = Enum.Material.Grass })
	end
	-- 나무(라이미아: 특수 나무 — 원작: 3단계 금속 경도, 가벼워 물에 잘 뜬다 / 파루네: 야자 형태)
	local count = if id == "PARUNE" then 40 elseif id == "RAIMIA" then 18 else 0
	for _ = 1, count do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(20, isl.r * 0.65)
		local p = c + Vector3.new(math.cos(a) * d, 3.5, math.sin(a) * d)
		local h = rng:NextNumber(14, 22)
		local trunkColor = if id == "RAIMIA" then Color3.fromRGB(196, 206, 214) else Color3.fromRGB(120, 96, 70)
		part(f, { Name = "Trunk", Size = Vector3.new(1.4, h, 1.4), CFrame = CFrame.new(p + Vector3.new(0, h / 2, 0)) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), 0, rng:NextNumber(-0.1, 0.1)), Color = trunkColor, Material = Enum.Material.Wood })
		part(f, { Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(9, 4, 9), CFrame = CFrame.new(p + Vector3.new(0, h, 0)), Color = Color3.fromRGB(70, 140, 70), Material = Enum.Material.Grass, CanCollide = false })
	end
	return f, c
end

-- 부두: 섬 가장자리에서 바다 쪽으로 나간 잔교 + 목적지마다 배 한 척
local function buildDock(folder: Instance, id: string)
	local isl = Floor6.ISLANDS[id]
	local c = islandCenter(id)
	local toCenter = Vector3.new(Floor6.ORIGIN.X - c.X, 0, Floor6.ORIGIN.Z - c.Z)
	local out = if toCenter.Magnitude > 1 then toCenter.Unit else Vector3.new(0, 0, -1)
	local base = c + out * (isl.r - 6) + Vector3.new(0, 2, 0)
	local pierCF = CFrame.lookAt(base, base + out)
	part(folder, { Name = "Pier", Size = Vector3.new(10, 1, 40), CFrame = pierCF * CFrame.new(0, 0, -18), Color = Color3.fromRGB(130, 96, 64), Material = Enum.Material.WoodPlanks })
	local dock = { id = id, out = out, boats = {}, stand = pierCF * CFrame.new(0, 3, -8) }
	local i = 0
	for dest in Floor6.SAIL[id] do
		i += 1
		local side = if i % 2 == 1 then 1 else -1
		local bcf = pierCF * CFrame.new(side * 11, -2, -14 - math.floor((i - 1) / 2) * 22)
		local boat = boatModel(folder, bcf, dest)
		dock.boats[dest] = boat
	end
	return dock, pierCF
end

---------------------------------------------------------------- 항해(배를 타고 섬 사이를 건너간다)
local sailing = {} :: { [Player]: boolean }
local waveLock = false -- 파루네 웨이브 중에는 바닷길이 파도로 막힌다(원작)

local function sail(player: Player, from: string, to: string, fast: boolean)
	local land = Floor6Service.land
	local r = rootOf(player)
	if not land or not r or sailing[player] then
		return
	end
	if waveLock and (from == "PARUNE" or to == "PARUNE") then
		notify(player, "파도가 바닷길을 막았다", "warn")
		return
	end
	local secs = Floor6.SAIL[from][to]
	local calm = from == "GATE" or to == "GATE" -- 7층 항로 = 무풍지대(설계)
	if calm then
		if fast then
			local ok = false
			PlayerData.update(player, function(d)
				if d.manastone >= Floor6.CALM_STONES then
					d.manastone -= Floor6.CALM_STONES
					ok = true
				end
			end)
			if not ok then
				notify(player, string.format("마석이 모자란다 (%d개 필요)", Floor6.CALM_STONES), "warn")
				return
			end
		else
			secs *= Floor6.CALM_SLOW
		end
	end
	if (player:GetAttribute("Tailwind") or 0) > os.clock() then
		secs /= 1.5 -- 벨라리오스 정수 [순풍](원작): 타고 있는 배의 이동 속도 +50%
	end
	sailing[player] = true
	local a = land.docks[from].stand.Position
	local b = land.docks[to].stand.Position
	local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Unit
	local boat = boatModel(land.folder, CFrame.lookAt(a, a + dir) * CFrame.new(0, -3, -20), to)
	local ch = player.Character :: Model
	r.Anchored = true
	local p0 = a + dir * 30
	local p1 = b - dir * 30
	local t0 = os.clock()
	while os.clock() - t0 < secs do
		if not ch.Parent then
			break
		end
		local t = (os.clock() - t0) / secs
		local p = p0:Lerp(p1, t)
		local sea = Vector3.new(p.X, Floor6.ORIGIN.Y + Floor6.SEA_Y, p.Z)
		local bob = math.sin(os.clock() * 2) * 0.4
		boat:PivotTo(CFrame.lookAt(sea, sea + dir) * CFrame.new(0, bob, 0))
		ch:PivotTo(CFrame.lookAt(sea + Vector3.new(0, 5.5 + bob, 2), sea + Vector3.new(0, 5.5, 2) + dir))
		task.wait()
	end
	boat:Destroy()
	r.Anchored = false
	sailing[player] = nil
	if ch.Parent then
		local stand = land.docks[to].stand
		teleport(player, CFrame.lookAt(stand.Position, stand.Position - land.docks[to].out))
	end
end

---------------------------------------------------------------- 파루네 섬: 배회 무리 + 웨이브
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

local function groundAt(p: Vector3): Vector3
	return Vector3.new(p.X, Floor6.ORIGIN.Y + 3.5, p.Z)
end

local function spawnPack(land, spot: Vector3, gen: number)
	local comp = Floor6.PACKS[land.rng:NextInteger(1, #Floor6.PACKS)]
	local entries = {}
	for _, id in rollPack(land.rng, comp) do
		local a = land.rng:NextNumber(0, math.pi * 2)
		table.insert(entries, { id = id, pos = groundAt(spot + Vector3.new(math.cos(a), 0, math.sin(a)) * land.rng:NextNumber(1, 7)) })
	end
	MonsterService.spawnMixed(entries, function()
		task.delay(Floor6.RESPAWN, function()
			if generation == gen then
				spawnPack(land, spot, gen)
			end
		end)
	end, { noNav = true })
end

-- 가르벨(원작): 처치 시 세 번까지 증식
table.insert(MonsterService.killListeners, function(rec)
	local split = rec.def.split
	if not split then
		return
	end
	local g = rec.splitGen or 0
	if g >= split then
		return
	end
	local at = rec.root.Position
	for k = -1, 1, 2 do
		local child = MonsterService.spawn(rec.id, at + Vector3.new(k * 2.5, 0, 0), false)
		if child then
			child.splitGen = g + 1
			child.nav = false
			child.wave = rec.wave
			if rec.wave then
				rec.wave.alive += 1
			end
		end
	end
end)

local function setWaveWall(land, on: boolean)
	for _, w in land.waveWall do
		w.Transparency = if on then 0.45 else 1
		w.CanCollide = on
	end
end

local function runWaves(land, gen: number, starter: Player)
	waveLock = true
	setWaveWall(land, true)
	local c = islandCenter("PARUNE")
	local r = Floor6.ISLANDS.PARUNE.r
	local function nearPlayers(): { Player }
		local list = {}
		for _, p in Players:GetPlayers() do
			local rr = rootOf(p)
			if rr and flat(rr.Position, c) <= r + 30 then
				table.insert(list, p)
			end
		end
		return list
	end
	local function say(text: string)
		for _, p in nearPlayers() do
			Remotes.CombatEvent:FireClient(p, { t = "note", text = text })
			Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.3, dur = 1.2 })
		end
	end
	for i, wave in Floor6.WAVES do
		if generation ~= gen then
			break
		end
		say(string.format("%d번째 웨이브", i))
		local state = { alive = 0 }
		local function spawnAt(id: string)
			local a = math.random() * math.pi * 2
			local at = groundAt(c + Vector3.new(math.cos(a), 0, math.sin(a)) * (r - 12)) -- 해안가에서 몰려온다(원작)
			local rec = MonsterService.spawn(id, at, false)
			if rec then
				rec.nav = false
				rec.wave = state
				rec.target = starter.Parent and starter or nil
				state.alive += 1
			end
		end
		for id, n in wave.mobs do
			for _ = 1, n do
				spawnAt(id)
			end
		end
		spawnAt(wave.boss)
		-- 다 잡을 때까지(섬에 아무도 없으면 끝)
		while generation == gen do
			task.wait(1)
			if state.alive <= 0 or #nearPlayers() == 0 then
				break
			end
		end
		if #nearPlayers() == 0 then
			break
		end
		if i < #Floor6.WAVES then
			task.wait(Floor6.WAVE_GAP)
		end
	end
	if #nearPlayers() > 0 then
		say("파도가 잦아들었다")
	end
	waveLock = false
	setWaveWall(land, false)
	land.waveReadyAt = os.clock() + Floor6.WAVE_COOLDOWN
end

-- 웨이브 몬스터가 죽으면 남은 수를 줄인다
table.insert(MonsterService.killListeners, function(rec)
	if rec.wave then
		rec.wave.alive -= 1
	end
end)

---------------------------------------------------------------- 만들기
function Floor6Service.generate(seed: number?)
	generation += 1
	local gen = generation
	local s = seed or (os.time() + math.random(1, 100000))
	local rng = Random.new(s)
	local old = Workspace:FindFirstChild("Floor6")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Floor6"
	local O = Floor6.ORIGIN
	-- 바다(형태만: 부품 판 하나. 빠지면 해안으로 끌어올린다)
	part(folder, {
		Name = "Sea", Size = Vector3.new(Floor6.SEA_HALF * 2, 1, Floor6.SEA_HALF * 2), CFrame = CFrame.new(O + Vector3.new(0, Floor6.SEA_Y - 0.5, 0)),
		Color = SEA, Material = Enum.Material.Glass, Transparency = 0.15, CanCollide = false, CanQuery = false,
	})
	local land = { folder = folder, rng = rng, docks = {}, waveWall = {}, waveReadyAt = 0 }
	for id in Floor6.ISLANDS do
		buildIsland(folder, id, rng)
		land.docks[id] = buildDock(folder, id)
	end
	-- 배: 목적지마다 「출항」(7층 항로는 마석 추진 / 노 젓기 둘)
	for from, dock in land.docks do
		for to, boat in dock.boats do
			local destName = Floor6.ISLANDS[to].name
			if from == "GATE" or to == "GATE" then
				local fast = prompt(boat.PrimaryPart, "출항 · 마석 추진(" .. Floor6.CALM_STONES .. "개)", destName, 0.6)
				fast.Triggered:Connect(function(p)
					sail(p, from, to, true)
				end)
				local slow = prompt(boat.PrimaryPart, "출항 · 노 젓기", destName, 0.6)
				slow.UIOffset = Vector2.new(0, 72)
				slow.KeyboardKeyCode = Enum.KeyCode.F
				slow.Triggered:Connect(function(p)
					sail(p, from, to, false)
				end)
			else
				local pr = prompt(boat.PrimaryPart, "출항", destName, 0.6)
				pr.Triggered:Connect(function(p)
					sail(p, from, to, false)
				end)
			end
		end
	end
	-- 라이미아: 도착 자리 + 기다리기 비석
	local rc = islandCenter("RAIMIA")
	land.start = CFrame.lookAt(rc + Vector3.new(0, 6, 40), rc + Vector3.new(0, 6, 80))
	local wait = part(folder, { Name = "Stele", Size = Vector3.new(6, 10, 1.4), CFrame = CFrame.new(rc + Vector3.new(0, 8, 20)), Color = Color3.fromRGB(200, 196, 186), Material = Enum.Material.Slate })
	DungeonRun.addWaitPrompt(wait)
	-- 파루네: 파도의 비석(웨이브 시작) + 파도 벽 + 배회 무리
	local pc = islandCenter("PARUNE")
	local pr6 = Floor6.ISLANDS.PARUNE.r
	local waveStone = part(folder, { Name = "WaveStone", Size = Vector3.new(6, 12, 1.6), CFrame = CFrame.new(pc + Vector3.new(0, 9, 0)), Color = Color3.fromRGB(70, 130, 150), Material = Enum.Material.Slate })
	local wp = prompt(waveStone, "파도에 맞서기", "파도의 비석", 1)
	wp.Triggered:Connect(function(p)
		if waveLock then
			return
		end
		if os.clock() < land.waveReadyAt then
			notify(p, string.format("파도가 잠잠하다 (%d초)", math.ceil(land.waveReadyAt - os.clock())), "warn")
			return
		end
		task.spawn(runWaves, land, gen, p)
	end)
	DungeonRun.addWaitPrompt(waveStone)
	for k = 0, 23 do
		local a = k / 24 * math.pi * 2
		local p = pc + Vector3.new(math.cos(a), 0, math.sin(a)) * (pr6 + 8)
		local w = part(folder, {
			Name = "WaveWall", Size = Vector3.new(4, 30, pr6 * 2 * math.pi / 24 + 2), CFrame = CFrame.lookAt(p + Vector3.new(0, 14, 0), pc + Vector3.new(0, 14, 0)) * CFrame.Angles(0, math.pi / 2, 0),
			Color = Color3.fromRGB(150, 220, 230), Material = Enum.Material.Glass, Transparency = 1, CanCollide = false, CanQuery = false,
		})
		table.insert(land.waveWall, w)
	end
	-- 항로의 끝: 7층 포탈
	local gc = islandCenter("GATE")
	local gate = part(folder, { Name = "Stele", Size = Vector3.new(7, 12, 1.6), CFrame = CFrame.new(gc + Vector3.new(0, 9, 0)), Color = Color3.fromRGB(46, 40, 42), Material = Enum.Material.Slate })
	part(folder, { Name = "Rune", Size = Vector3.new(4.6, 8, 0.2), CFrame = gate.CFrame * CFrame.new(0, 0.4, -0.85), Color = Color3.fromRGB(140, 120, 255), Material = Enum.Material.Neon, Transparency = 0.1, CanCollide = false, CanQuery = false })
	local gp = prompt(gate, "들어가기", "7층 · 암흑대륙", 0.5)
	gp.Triggered:Connect(function(p)
		if Floor6Service.onSeventh and Floor6Service.onSeventh(p, "DARK") then
			return
		end
		DungeonRun.finish(p, "leave")
		local ch = p.Character
		if ch then
			ch:PivotTo(plazaCFrame())
		end
		notify(p, "7층 「암흑대륙」 준비 중")
	end)
	DungeonRun.addWaitPrompt(gate)
	-- 그랜드록 동쪽 끝: 빙해를 건너 7층 아이스록으로(원작: 극동부 그랜드록을 넘어 닿는다. 건너는 방식은 설계)
	local kc = islandCenter("GRANDROCK")
	local kr = Floor6.ISLANDS.GRANDROCK.r
	local ice = part(folder, { Name = "IceStele", Size = Vector3.new(7, 12, 1.6), CFrame = CFrame.lookAt(kc + Vector3.new(kr - 24, 9, 0), kc + Vector3.new(kr + 100, 9, 0)), Color = Color3.fromRGB(170, 200, 220), Material = Enum.Material.Slate })
	part(folder, { Name = "IceRune", Size = Vector3.new(4.6, 8, 0.2), CFrame = ice.CFrame * CFrame.new(0, 0.4, -0.85), Color = Color3.fromRGB(150, 220, 255), Material = Enum.Material.Neon, Transparency = 0.1, CanCollide = false, CanQuery = false })
	part(folder, { Name = "IceFloe", Size = Vector3.new(60, 1, 120), CFrame = CFrame.new(kc + Vector3.new(kr + 50, -0.3, 0)), Color = Color3.fromRGB(220, 236, 246), Material = Enum.Material.Glacier })
	local ip = prompt(ice, "빙해 건너기", "7층 · 아이스록", 0.8)
	ip.Triggered:Connect(function(p)
		if not (Floor6Service.onSeventh and Floor6Service.onSeventh(p, "ICE")) then
			notify(p, "7층 「아이스록」 준비 중")
		end
	end)
	DungeonRun.addWaitPrompt(ice)
	folder.Parent = Workspace
	Floor6Service.land = land
	-- 배회 무리(파루네 안쪽)
	for _ = 1, Floor6.PACK_SPOTS do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(30, pr6 * 0.7)
		spawnPack(land, pc + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d), gen)
	end
	local parts = 0
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	print(string.format("[Floor6] 생성 완료 seed=%d, 부품 %d", s, parts))
	if Floor6Service.hidden then
		Floor6Service.hidden.build(land, s)
	end
	return land
end

-- 5층 망령의 협곡 6층 포탈로 들어왔을 때
function Floor6Service.enter(player: Player): boolean
	local land = Floor6Service.land
	if not land or not player.Character then
		return false
	end
	teleport(player, land.start)
	if not DungeonRun.inRun(player) then
		DungeonRun.start(player)
	end
	DungeonRun.setFloor(player, 6, nil)
	return true
end

-- 바다에 빠지면 가까운 섬 해안으로(형태만: 수영 없음)
local function tick()
	local land = Floor6Service.land
	if not land then
		return
	end
	for _, player in Players:GetPlayers() do
		local r = rootOf(player)
		local where = r and (Floor6.islandAt(r.Position) or Floor6.deepAt(r.Position))
		if player:GetAttribute("Floor6Island") ~= where then
			player:SetAttribute("Floor6Island", where)
			if where and DungeonRun.inRun(player) then
				player:SetAttribute("RunFloorName", Floor6.NAME .. " · " .. Floor6.name(where))
			end
		end
		if where == "ATLANTE" or where == "RUINS" then
			continue
		end
		if r and where and not sailing[player] and r.Position.Y < Floor6.ORIGIN.Y + Floor6.SEA_Y - 3 then
			local best, bd = "RAIMIA", math.huge
			for id in Floor6.ISLANDS do
				local d = flat(r.Position, islandCenter(id))
				if d < bd then
					best, bd = id, d
				end
			end
			local c = islandCenter(best)
			local dir = Vector3.new(r.Position.X - c.X, 0, r.Position.Z - c.Z)
			dir = if dir.Magnitude > 1 then dir.Unit else Vector3.new(1, 0, 0)
			teleport(player, CFrame.new(c + dir * (Floor6.ISLANDS[best].r - 10) + Vector3.new(0, 6, 0)))
		end
	end
end

function Floor6Service.start()
	Floor6Service.generate()
	task.spawn(function()
		while true do
			task.wait(0.5)
			local ok, err = pcall(tick)
			if not ok then
				warn("[Floor6] 오류:", err)
			end
			if Floor6Service.hidden then
				local ok2, err2 = pcall(Floor6Service.hidden.tick, os.clock())
				if not ok2 then
					warn("[Floor6Deep] 오류:", err2)
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		sailing[p] = nil
	end)
end

Floor6Service.sail = sail
return Floor6Service
