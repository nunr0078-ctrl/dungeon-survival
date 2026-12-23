-- 2층. 1층 포탈 비석 방위마다 지역이 다르다: 북 고블린 숲(숲) · 동 짐승의 소굴(협곡) · 남 망자의 땅(황무지) · 서 바위사막(사막).
-- 원작 근거는 Config/Floor2.luau 머리말. 바위사막은 모래 바다에서 샌드웜을 잡다 보면 데쓰웜이 솟는다.
-- 포탈 구슬(3층 가는 포탈·1층 돌아가는 포탈)마다 「던전이 끝날 때까지 기다리기」(바로 귀환)가 붙는다.
-- 아래는 고블린 숲 기준 설명. 짐승의 소굴은 출구 비석 하나, 덫 대신 쓰레기 더미 밑 구덩이, 동굴 소굴 + 길목 배회 무리.
--   도착 빈터 가운데에 1층으로 돌아가는 포탈(원작: 언제든 돌아갈 수 있음)
--   포탈 비석 8개(최외곽부) 중 진짜는 하나(판마다 무작위): 진짜가 열리면 나머지는 전부 돌덩이(원작).
--   가짜에 손 대면 그 비석만 돌덩이. 진짜 포탈 → 3층 순례자의 길(지역마다 도착 필드가 다르다)
--   쇠 덫은 숲 전체에 지형처럼, 고블린 무리는 굴에서 나오고 다시 굴에서 리젠, 외곽부엔 홉고블린
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Floor1 = require(ReplicatedStorage.Shared.Config.Floor1)
local Floor2 = require(ReplicatedStorage.Shared.Config.Floor2)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local MonsterService = require(script.Parent.MonsterService)
local SpawnPool = require(script.Parent.SpawnPool)
local ForestGenerator = require(script.Parent.ForestGenerator)
local CanyonGenerator = require(script.Parent.CanyonGenerator)
local WastelandGenerator = require(script.Parent.WastelandGenerator)
local DesertGenerator = require(script.Parent.DesertGenerator)
local Floor1Service = require(script.Parent.Floor1Service)
local DungeonRun = require(script.Parent.DungeonRunService)

local Floor2Service = {}
Floor2Service.regions = {} :: { [string]: any }
local generation: { [string]: number } = {}

local FIRST_PORTAL_EXP = Floor1.FIRST_PORTAL_EXP -- 2층 포탈 첫 개방(원작에 층별 차이 없음 → 1층과 같게)

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function plazaCFrame(): CFrame
	local spawn = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	return if spawn then spawn.CFrame + Vector3.new(0, 4, 0) else CFrame.new(0, 6, 0)
end

---------------------------------------------------------------- 비석
local function toStone(stele: BasePart)
	local prompt = stele:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt:Destroy()
	end
	local runes = stele:FindFirstChild("Runes")
	if runes then
		runes:Destroy()
	end
	TweenService:Create(stele, TweenInfo.new(0.8), { Color = Color3.fromRGB(46, 46, 50) }):Play()
	Remotes.CombatEvent:FireAllClients({ t = "burst", pos = stele.Position, r = 2.6, color = Color3.fromRGB(120, 116, 110), dur = 0.5 })
end

-- 3층으로: Floor3Service 가 이어 준다(Floor2Service.onThirdFloor). 없으면 판을 끝내고 광장으로
Floor2Service.onThirdFloor = nil :: ((Player, string) -> boolean)?
local function goThirdFloor(player: Player, where: string, dir: string)
	if Floor2Service.onThirdFloor and Floor2Service.onThirdFloor(player, dir) then
		return
	end
	DungeonRun.finish(player, "leave")
	local ch = player.Character
	if ch then
		ch:PivotTo(plazaCFrame())
	end
	notify(player, "3층 「" .. where .. "」 준비 중")
end

-- 3층 도착 지점(원작, 루트마다 스타트 포인트가 다르다): 고블린 숲 → 녹빛꼬리 습지, 짐승의 소굴 → 강철바위 언덕,
-- 망자의 땅 → 칠흑의 강어귀. 바위사막 → 황혼의 비탈길(2층 작업 때 정한 연결)
local THIRD_ARRIVAL = { N = "녹빛꼬리 습지", E = "강철바위 언덕", S = "칠흑의 강어귀", W = "황혼의 비탈길" }

local function openReal(forest, stele: BasePart, opener: Player)
	forest.opened = true
	for _, s in forest.steles do
		if s.part ~= stele then
			toStone(s.part)
		end
	end
	local prompt = stele:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		prompt:Destroy()
	end
	local center = stele.Position + stele.CFrame.LookVector * 4 + Vector3.new(0, -4.5, 0) + Vector3.new(0, 5, 0)
	local orb = Instance.new("Part")
	orb.Name = "PortalOrb"
	orb.Shape = Enum.PartType.Ball
	orb.Material = Enum.Material.Neon
	orb.Color = Color3.fromRGB(132, 160, 112) -- 12-23 번짐에 타지 않게 어둡게
	orb.Anchored = true
	orb.CanCollide = false
	orb.Size = Vector3.new(0.5, 0.5, 0.5)
	orb.Transparency = 0.15
	orb.CFrame = CFrame.new(center)
	orb.Parent = forest.folder
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(210, 240, 200)
	light.Range = 24
	light.Brightness = 0.9
	light.Parent = orb
	TweenService:Create(orb, TweenInfo.new(0.8, Enum.EasingStyle.Back), { Size = Vector3.new(6, 6, 6) }):Play()
	local enter = Instance.new("ProximityPrompt")
	enter.ActionText = "들어가기"
	local where = THIRD_ARRIVAL[forest.dir] or "순례자의 길"
	enter.ObjectText = "3층 · " .. where
	enter.HoldDuration = 0
	enter.MaxActivationDistance = 10
	enter.RequiresLineOfSight = false
	enter.Parent = orb
	enter.Triggered:Connect(function(player)
		goThirdFloor(player, where, forest.dir)
	end)
	DungeonRun.addWaitPrompt(orb)
	PlayerData.addExp(opener, FIRST_PORTAL_EXP)
	Remotes.CombatEvent:FireClient(opener, { t = "note", text = string.format("포탈 첫 개방 +%d EXP", FIRST_PORTAL_EXP) })
end

local function setupSteles(forest)
	for i, s in forest.steles do
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "손 대기"
		prompt.ObjectText = "포탈 비석"
		prompt.HoldDuration = 0.8
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = s.part
		prompt.Triggered:Connect(function(player)
			if forest.opened or forest ~= Floor2Service.regions[forest.dir] then
				return
			end
			if i == forest.real then
				openReal(forest, s.part, player)
			else
				toStone(s.part)
			end
		end)
	end
end

---------------------------------------------------------------- 돌아가는 포탈(도착 지점)
local function backToFirst(player: Player, dir: string)
	local portal
	for _, p in Floor1Service.cave and Floor1Service.cave.portals or {} do
		if p.dir == dir then
			portal = p
		end
	end
	local ch = player.Character
	if not portal or not ch then
		return
	end
	local stele = portal.stele
	local at = stele.Position + portal.facing * 10
	ch:PivotTo(CFrame.lookAt(at, at + portal.facing))
	DungeonRun.setFloor(player, 1)
end

local function buildReturnPortal(forest)
	local orb = Instance.new("Part")
	orb.Name = "ReturnPortal"
	orb.Shape = Enum.PartType.Ball
	orb.Material = Enum.Material.Neon
	orb.Color = Color3.fromRGB(132, 160, 112) -- 12-23 번짐에 타지 않게 어둡게
	orb.Anchored = true
	orb.CanCollide = false
	orb.Size = Vector3.new(6, 6, 6)
	orb.Transparency = 0.15
	orb.CFrame = CFrame.new(forest.arrival + Vector3.new(0, 5, 0))
	orb.Parent = forest.folder
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(210, 240, 200)
	light.Range = 22
	light.Brightness = 0.7
	light.Parent = orb
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "들어가기"
	prompt.ObjectText = "1층 · 수정동굴"
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = orb
	prompt.Triggered:Connect(function(player)
		backToFirst(player, forest.dir)
	end)
	DungeonRun.addWaitPrompt(orb)
end

---------------------------------------------------------------- 덫·무리
local function placeTraps(forest)
	local R = Floor2.REGIONS[forest.dir]
	local rng = forest.rng
	local O = R.origin
	local trapFolder = Instance.new("Folder")
	trapFolder.Name = "Traps"
	trapFolder.Parent = forest.folder
	local placed, tries = 0, 0
	while placed < R.traps and tries < R.traps * 10 do
		tries += 1
		local p = O + Vector3.new(rng:NextNumber(-R.width / 2 + 6, R.width / 2 - 6), 0, rng:NextNumber(-R.length / 2 + 6, R.length / 2 - 6))
		if Vector3.new(p.X - forest.arrival.X, 0, p.Z - forest.arrival.Z).Magnitude > R.trapSafe then
			local trap = Floor1Service.placeTrap(forest.groundAt(p), trapFolder)
			-- 2층 덫은 쇠 덫(원작: 돌로 맞히면 쇳소리), 낙엽에 덮여 있다
			trap.Material = Enum.Material.CorrodedMetal
			trap.Color = Color3.fromRGB(70, 64, 52)
			placed += 1
		end
	end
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

-- spot = { pos }, comp = 무리 구성(또는 자리를 받아 구성을 고르는 함수), spread = 퍼지는 반경
--   pool(12-23) = SpawnPool: 쓰러지면 비어 있는 다른 자리에서 다시, 구성도 다시 고름. 없으면 예전처럼 같은 자리
local function spawnAt(forest, spot, compOf, spread: number, gen: number, pool, index: number?)
	local comp = if type(compOf) == "function" then compOf(spot) else compOf
	local R = Floor2.REGIONS[forest.dir]
	local navOpt = if forest.nav then { nav = forest.nav, bold = true, floor = 2 } else { noNav = true, bold = true, floor = 2 }
	local rng = forest.rng
	local entries = {}
	for _, id in rollPack(rng, comp) do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(0, spread)
		table.insert(entries, { id = id, pos = forest.groundAt(spot.pos + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)) })
	end
	MonsterService.spawnMixed(entries, function()
		task.delay(R.respawn, function()
			if generation[forest.dir] == gen then
				if pool and index then
					local s2, i2 = pool:move(index)
					spawnAt(forest, s2, compOf, spread, gen, pool, i2)
				else
					spawnAt(forest, spot, compOf, spread, gen)
				end
			end
		end)
	end, navOpt)
end

local function pick(rng: Random, list)
	return list[rng:NextInteger(1, #list)]
end

local function populate(forest, gen: number)
	local R = Floor2.REGIONS[forest.dir]
	local function spread(spots, compOf, radius: number) -- 자리 돌려쓰기(12-23)
		local pool = SpawnPool.new(spots)
		pool:fill(function(spot, i)
			spawnAt(forest, spot, compOf, radius, gen, pool, i)
		end)
	end
	if R.kind == "desert" then
		-- 바위사막: 입구 쪽은 코볼트 3인조·노움, 깊은 쪽은 스톤골렘·거석병·샌드맨. 모래 바다엔 샌드웜
		spread(forest.spots, function(spot)
			return pick(forest.rng, R.zones[spot.zone].packs)
		end, 5)
		for _, w in forest.worms do
			spawnAt(forest, w, { Sandworm = { 1, 1 } }, 0, gen)
		end
		return
	end
	if R.kind == "wasteland" then
		-- 망자의 땅: 남쪽 입구는 스켈레톤·구울, 가운데는 데스핀드 영역, 북쪽은 키메라·구울로드·듀라한. 밴시는 떠돌고(먼저 안 침), 해골쥐는 그냥 돌아다님
		spread(forest.spots, function(spot)
			return pick(forest.rng, R.zones[spot.zone].packs)
		end, 6)
		for _, b in forest.banshees do
			spawnAt(forest, b, { Banshee = { 1, 1 } }, 0, gen)
		end
		for _, r in forest.rats do
			spawnAt(forest, r, { SkullRat = { 1, 2 } }, 3, gen)
		end
		return
	end
	if R.kind == "canyon" then
		-- 짐승의 소굴: 몬스터 대부분은 절벽 동굴에, 길목에도 돌아다니는 무리. 깊은 곳(검은 절벽)은 8등급만
		spread(forest.dens, function(den)
			return pick(forest.rng, if den.deep then R.deepDenPacks else R.denPacks)
		end, 6)
		spread(forest.roams, function(spot)
			return pick(forest.rng, if spot.deep then R.deepRoamPacks else R.roamPacks)
		end, 6)
		return
	end
	spread(forest.holes, R.pack, 8) -- 고블린은 굴에서 나온다
	spread(forest.hobSpots, R.hob, 3) -- 외곽부 홉고블린
end

---------------------------------------------------------------- 데쓰웜(바위사막)
-- 원작: 샌드웜을 잡고 조건이 맞으면 바닥이 흔들리고 모래폭풍이 불며 데쓰웜이 상체만 땅 위로 솟는다.
-- 조건(설계): 모래 바다 안에서 샌드웜을 R.deathworm.kills 마리 잡으면. 흔들림 3초 뒤 모래 바다에서 솟는다
local function playersIn(dir: string): { Player }
	local list = {}
	for _, p in Players:GetPlayers() do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r and Floor2.contains(dir, r.Position) then
			table.insert(list, p)
		end
	end
	return list
end

local function summonDeathworm(land, near: Vector3)
	local dir = land.dir
	land.deathworm = true -- 솟는 중
	land.wormKills = 0
	Workspace:SetAttribute("Sandstorm" .. dir, true)
	for _, p in playersIn(dir) do
		Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.45, dur = 3.2 })
	end
	local sea = land.sea
	local off = Vector3.new(near.X - sea.pos.X, 0, near.Z - sea.pos.Z)
	if off.Magnitude > sea.r * 0.5 then
		off = off.Unit * sea.r * 0.5
	end
	local at = land.groundAt(sea.pos + off)
	task.delay(3, function()
		if Floor2Service.regions[dir] ~= land then
			return
		end
		Remotes.CombatEvent:FireAllClients({ t = "burst", pos = at, r = 16, color = Color3.fromRGB(176, 146, 104), dur = 1 })
		local rec = MonsterService.spawn("Deathworm", at, false)
		land.deathworm = rec
		-- 쓰러지거나 다시 파고들면 모래폭풍이 그친다
		while rec and not rec.dead do
			task.wait(1)
		end
		if Floor2Service.regions[dir] == land then
			land.deathworm = nil
			Workspace:SetAttribute("Sandstorm" .. dir, nil)
		end
	end)
end

table.insert(MonsterService.killListeners, function(rec)
	if rec.id ~= "Sandworm" then
		return
	end
	for dir, land in Floor2Service.regions do
		local R = Floor2.REGIONS[dir]
		if R.deathworm and land.sea and not land.deathworm then
			local p = rec.root.Position
			if Vector3.new(p.X - land.sea.pos.X, 0, p.Z - land.sea.pos.Z).Magnitude <= land.sea.r + 12 then
				land.wormKills += 1
				if land.wormKills >= R.deathworm.kills then
					summonDeathworm(land, p)
				end
			end
		end
	end
end)

---------------------------------------------------------------- 공개 함수
function Floor2Service.generate(dir: string, seed: number?)
	generation[dir] = (generation[dir] or 0) + 1
	local s = seed or (os.time() + math.random(1, 100000))
	local t0 = os.clock()
	local R = Floor2.REGIONS[dir]
	if R.kind == "desert" then
		Workspace:SetAttribute("Sandstorm" .. dir, nil)
		local land = DesertGenerator.generate(dir, s)
		land.wormKills = 0
		Floor2Service.regions[dir] = land
		setupSteles(land)
		buildReturnPortal(land)
		populate(land, generation[dir])
		print(string.format("[Floor2 %s] 생성 완료 seed=%d, %.2f초, 무리 자리 %d, 샌드웜 %d", dir, s, os.clock() - t0, #land.spots, #land.worms))
		return land
	end
	if R.kind == "wasteland" then
		local land = WastelandGenerator.generate(dir, s)
		Floor2Service.regions[dir] = land
		setupSteles(land)
		buildReturnPortal(land)
		populate(land, generation[dir])
		print(string.format("[Floor2 %s] 생성 완료 seed=%d, %.2f초, 무리 자리 %d, 밴시 %d, 해골쥐 %d", dir, s, os.clock() - t0, #land.spots, #land.banshees, #land.rats))
		return land
	end
	if R.kind == "canyon" then
		local canyon = CanyonGenerator.generate(dir, s)
		Floor2Service.regions[dir] = canyon
		setupSteles(canyon)
		buildReturnPortal(canyon)
		populate(canyon, generation[dir])
		print(string.format("[Floor2 %s] 생성 완료 seed=%d, %.2f초, 동굴 %d, 배회 %d, 구덩이 %d, 출구까지 %d칸", dir, s, os.clock() - t0, #canyon.dens, #canyon.roams, #canyon.pits, canyon.exitDist or -1))
		return canyon
	end
	local forest = ForestGenerator.generate(dir, s)
	Floor2Service.regions[dir] = forest
	setupSteles(forest)
	buildReturnPortal(forest)
	placeTraps(forest)
	populate(forest, generation[dir])
	print(string.format("[Floor2 %s] 생성 완료 seed=%d, %.2f초, 굴 %d, 홉고블린 자리 %d, 비석 %d(진짜 %d)", dir, s, os.clock() - t0, #forest.holes, #forest.hobSpots, #forest.steles, forest.real))
	return forest
end

function Floor2Service.enter(player: Player, dir: string): boolean
	local forest = Floor2Service.regions[dir]
	local ch = player.Character
	if not forest or not ch then
		return false
	end
	ch:PivotTo(forest.start)
	Remotes.RunEvent:FireClient(player, { t = "face", look = forest.start.LookVector }) -- 카메라를 갈 방향 뒤로
	if not DungeonRun.inRun(player) then
		DungeonRun.start(player)
	end
	DungeonRun.setFloor(player, 2, dir)
	return true
end

function Floor2Service.start()
	Floor1Service.onPortal = function(player: Player, dir: string): boolean
		return Floor2Service.enter(player, dir)
	end
	for dir in Floor2.REGIONS do
		Floor2Service.generate(dir)
	end
	-- 짐승의 소굴 구덩이: 쓰레기 더미 덮개를 밟고 빠지면 피해 + 잠깐 둔화(구덩이는 비탈이라 걸어 나올 수 있다)
	local inPit: { [Player]: boolean } = {}
	task.spawn(function()
		while true do
			task.wait(0.15)
			for _, player in Players:GetPlayers() do
				local ch = player.Character
				local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
				local hum = ch and ch:FindFirstChildOfClass("Humanoid")
				local now = false
				if root and hum then
					local p = root.Position
					for dir, region in Floor2Service.regions do
						local R = Floor2.REGIONS[dir]
						if region.pits and Floor2.contains(dir, p) then
							for _, pit in region.pits do
								if Vector3.new(p.X - pit.pos.X, 0, p.Z - pit.pos.Z).Magnitude < pit.r and p.Y < pit.pos.Y + 1 then
									now = true
									if not inPit[player] and Floor1Service.damagePlayer then
										Floor1Service.damagePlayer(player, hum.MaxHealth * R.pitDamage, nil, { trap = true })
										if Floor1Service.statusPlayer then
											Floor1Service.statusPlayer(player, { slow = { mult = 0.6, dur = 1.5 } })
										end
									end
									break
								end
							end
						end
					end
				end
				inPit[player] = if now then true else nil
			end
		end
	end)
end

return Floor2Service
