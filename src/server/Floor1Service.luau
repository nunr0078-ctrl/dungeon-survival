-- 1층 수정동굴 운영: 지형 생성, 몬스터 무리·고블린 덫 배치, 포탈 비석, 입장, 계층군주 경보(수정이 붉게)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Floor1 = require(ReplicatedStorage.Shared.Config.Floor1)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local MonsterService = require(script.Parent.MonsterService)
local CaveGenerator = require(script.Parent.CaveGenerator)
local DungeonRun = require(script.Parent.DungeonRunService)

local Floor1Service = {}
Floor1Service.cave = nil :: any
Floor1Service.statusPlayer = nil :: ((Player, any) -> ())?
Floor1Service.damagePlayer = nil :: ((Player, number, Vector3, any?) -> ())?

local generation = 0
local trapFolder: Folder
local occupied: { [number]: boolean } = {} -- 몬스터 무리가 있는 칸 (시작 위치에서 피함)

local function notify(player: Player, text: string, kind: string?)
	Remotes.CombatEvent:FireClient(player, { t = "note", text = text, kind = kind })
end

local function playerRoot(player: Player): BasePart?
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hum and root and hum.Health > 0 then
		return root
	end
	return nil
end

---------------------------------------------------------------- 고블린 덫
local function placeTrap(pos: Vector3, parent: Instance?)
	local trap = Instance.new("Part")
	trap.Name = "GoblinTrap"
	trap.Size = Vector3.new(3, 0.25, 3)
	trap.Anchored = true
	trap.CanCollide = false
	trap.CanQuery = false
	trap.CanTouch = false
	trap.Material = Enum.Material.WoodPlanks
	trap.Color = Color3.fromRGB(78, 62, 48)
	trap.Transparency = 0.82 -- 어둠 속에선 잘 안 보인다 (요정·수인은 화면에서 보임)
	trap.CFrame = CFrame.new(pos + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, math.random() * math.pi, 0)
	CollectionService:AddTag(trap, "GoblinTrap")
	trap.Parent = parent or trapFolder
	return trap
end

local function triggerTrap(trap: BasePart, player: Player)
	trap:Destroy()
	local cfg = Monsters.TRAP
	local root = playerRoot(player)
	if Floor1Service.damagePlayer then
		Floor1Service.damagePlayer(player, cfg.damage, trap.Position, { trap = true })
	end
	if Floor1Service.statusPlayer then
		Floor1Service.statusPlayer(player, { root = cfg.root, poison = cfg.poison })
	end
	if root then
		Remotes.CombatEvent:FireAllClients({ t = "burst", pos = trap.Position + Vector3.new(0, 0.5, 0), r = 2, color = Color3.fromRGB(150, 110, 70), dur = 0.3 })
	end
	notify(player, "덫!")
end

local function groundPoint(cell, spread: number): Vector3
	local cave = Floor1Service.cave
	local base = cell.pos
	for _ = 1, 8 do
		local a = math.random() * math.pi * 2
		local p = base + Vector3.new(math.cos(a), 0, math.sin(a)) * math.random() * spread
		local hit = Workspace:Raycast(p + Vector3.new(0, 8, 0), Vector3.new(0, -20, 0))
		if hit and hit.Instance == Workspace.Terrain and hit.Material ~= Enum.Material.Water and not cave:isSafe(p) then
			return hit.Position
		end
	end
	return base
end

---------------------------------------------------------------- 몬스터 무리
local function spawnGroupAt(cell, id: string, gen: number)
	local size = Floor1.GROUP_SIZE[id]
	local count = math.random(size[1], size[2])
	local positions = {}
	for _ = 1, count do
		table.insert(positions, groundPoint(cell, 6))
	end
	if id == "Goblin" then -- 고블린은 근처에 덫을 깔아 둔다
		local traps = Floor1.TRAPS_PER_GOBLIN_GROUP
		for _ = 1, math.random(traps[1], traps[2]) do
			placeTrap(groundPoint(cell, 12))
		end
	end
	MonsterService.spawnGroup(id, positions, function()
		task.delay(Floor1.GROUP_RESPAWN, function()
			if generation == gen then
				spawnGroupAt(cell, id, gen)
			end
		end)
	end)
end

local function populate(gen: number)
	-- 구역(중심부·동서남북)마다 칸 수 × GROUP_CHANCE 만큼 「정확히」 뽑는다.
	-- (예전엔 칸마다 따로 확률을 굴려서 판마다 한 방위에 무리가 몰리는 일이 있었다: 동쪽 늑대 37마리 vs 북쪽 고블린 13마리)
	local cave = Floor1Service.cave
	table.clear(occupied)
	local zones = {}
	for k, cell in cave.cells do
		if k ~= 0 and not cell.isPortal then
			local z = if cell.ring <= Floor1.RING_CENTER then "center" else cell.dir
			zones[z] = zones[z] or {}
			table.insert(zones[z], { k = k, cell = cell })
		end
	end
	for z, list in zones do
		for i = #list, 2, -1 do
			local j = math.random(1, i)
			list[i], list[j] = list[j], list[i]
		end
		local n = math.floor(#list * Floor1.GROUP_CHANCE + 0.5)
		for i = 1, math.min(n, #list) do
			local e = list[i]
			-- 중심부: 네 종이 고르게 돌아가며 나온다
			local id = if z == "center" then Floor1.QUADRANT_MONSTER[Floor1.DIRS[(i - 1) % 4 + 1]] else Floor1.QUADRANT_MONSTER[z]
			occupied[e.k] = true
			spawnGroupAt(e.cell, id, gen)
		end
	end
end

---------------------------------------------------------------- 포탈 비석
local function plazaSpawnCFrame(): CFrame
	local spawn = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	if spawn then
		return spawn.CFrame + Vector3.new(0, 4, 0)
	end
	return CFrame.new(0, 6, 0)
end

local function goSecondFloor(player: Player, portal)
	-- 만들어진 2층 지역이면 그리로(Floor2Service 가 연결)
	if Floor1Service.onPortal and Floor1Service.onPortal(player, portal.dir) then
		return
	end
	-- 아직 없는 지역: 판을 끝내고(손실 없음) 광장으로 돌려보낸다
	DungeonRun.finish(player, "leave")
	local char = player.Character
	if char then
		char:PivotTo(plazaSpawnCFrame())
	end
	notify(player, string.format("2층 「%s」 준비 중 · 광장으로 귀환", portal.to))
end

local function openPortal(player: Player, portal)
	if portal.opened then
		return
	end
	portal.opened = true
	local stele = portal.stele
	local center = stele.Position + portal.facing * 4 + Vector3.new(0, 0.5, 0)
	local orb = Instance.new("Part")
	orb.Name = "PortalOrb"
	orb.Shape = Enum.PartType.Ball
	orb.Material = Enum.Material.Neon
	orb.Color = Color3.fromRGB(235, 228, 255)
	orb.Anchored = true
	orb.CanCollide = false
	orb.Size = Vector3.new(0.5, 0.5, 0.5)
	orb.Transparency = 0.15
	orb.CFrame = CFrame.new(center)
	orb.Parent = portal.stele.Parent
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(220, 210, 255)
	light.Range = 22
	light.Brightness = 2
	light.Parent = orb
	TweenService:Create(orb, TweenInfo.new(0.8, Enum.EasingStyle.Back), { Size = Vector3.new(6, 6, 6) }):Play()

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "들어가기"
	prompt.ObjectText = "2층 · " .. portal.to
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = orb
	prompt.Triggered:Connect(function(p)
		goSecondFloor(p, portal)
	end)
	DungeonRun.addWaitPrompt(orb)

	PlayerData.addExp(player, Floor1.FIRST_PORTAL_EXP)
	Remotes.CombatEvent:FireClient(player, { t = "note", text = string.format("포탈 첫 개방 +%d EXP", Floor1.FIRST_PORTAL_EXP) })
end

local function setupPortals()
	for _, portal in Floor1Service.cave.portals do
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "손 대기"
		prompt.ObjectText = "포탈 비석"
		prompt.HoldDuration = 0.8
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = portal.stele
		prompt.Triggered:Connect(function(player)
			if portal.opened then
				return
			end
			openPortal(player, portal)
			prompt.Enabled = false
		end)
	end
end

---------------------------------------------------------------- 공개 함수
Floor1Service.placeTrap = placeTrap -- 2층 고블린 숲도 같은 덫을 쓴다
Floor1Service.onGate = nil :: ((Player) -> boolean)? -- 광장 포탈 「입장」: 마을 서버면 던전 서버로(true = 처리함, 12-11)
Floor1Service.onPortal = nil :: ((Player, string) -> boolean)? -- 포탈 비석 방위 → 2층 지역(만들어진 곳이면 true)

function Floor1Service.generate(seed: number?)
	generation += 1
	local gen = generation
	MonsterService.clearAll()
	if trapFolder then
		trapFolder:ClearAllChildren()
	end
	local s = seed or (os.time() + math.random(1, 100000))
	local t0 = os.clock()
	local cave = CaveGenerator.generate(s)
	Floor1Service.cave = cave
	MonsterService.nav = cave
	Workspace:SetAttribute("Floor1Seed", s)
	setupPortals()
	populate(gen)
	print(string.format("[Floor1] 생성 완료 seed=%d, %.2f초, 수정 %d개, 빛 %d개", s, os.clock() - t0, #cave.crystals, #cave.lights))
	return cave
end

-- 1층으로 들어간다. 원작처럼 시작 위치는 무작위
function Floor1Service.enter(player: Player)
	local cave = Floor1Service.cave
	local char = player.Character
	if not cave or not char then
		return
	end
	-- 몬스터 무리가 있는 칸과 그 이웃 칸은 피한다 (들어오자마자 둘러싸이지 않게)
	local avoid = {}
	for k in occupied do
		for _, d in { 0, 1, -1, 100, -100 } do
			avoid[k + d] = true
		end
	end
	local pos, cell = cave:randomStart(avoid)
	char:PivotTo(CFrame.new(pos))
	DungeonRun.start(player) -- 30분 판 시작(이미 판 안이면 그대로) — 층 이름은 화면 연출로 뜬다
end

-- 계층군주가 소환되면 땅이 울리고 수정 빛이 보라 → 빨강으로 바뀐다 (원작)
function Floor1Service.setAlert(on: boolean)
	local cave = Floor1Service.cave
	if not cave then
		return
	end
	local info = TweenInfo.new(2.5)
	for _, part in cave.crystals do
		if part.Parent then
			local base = part:GetAttribute("BaseColor")
			TweenService:Create(part, info, { Color = if on then Floor1.ALERT_COLOR else base }):Play()
		end
	end
	for _, light in cave.lights do
		if light.Parent then
			local base = light:GetAttribute("BaseColor")
			TweenService:Create(light, info, { Color = if on then Floor1.ALERT_COLOR else base }):Play()
		end
	end
	if on then
		for _, p in Players:GetPlayers() do
			local root = playerRoot(p)
			if root and Floor1.contains(root.Position) then
				Remotes.CombatEvent:FireClient(p, { t = "shake", dur = 2.5 })
				notify(p, "땅이 울린다 · 수정이 붉게 물든다")
			end
		end
	end
	Workspace:SetAttribute("Floor1Alert", on)
end

function Floor1Service.start()
	trapFolder = Instance.new("Folder")
	trapFolder.Name = "Traps"
	trapFolder.Parent = Workspace

	Floor1Service.generate()

	-- 광장 던전 입구에 「1층 입장」 (매칭·전용 서버 텔레포트는 다음 단계)
	local gate = Workspace:FindFirstChild("Plaza") and Workspace.Plaza:FindFirstChild("DungeonGate")
	local portalPart = gate and gate:FindFirstChild("Portal")
	if portalPart then
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "입장"
		prompt.ObjectText = "던전 1층 · 수정동굴"
		prompt.HoldDuration = 0.5
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		-- 원형 포탈(DS_Portal) 고리 안 원판이라 중심이 높음 → 손잡이는 원판 아래쪽(단상 높이)에 단다
		local anchor = Instance.new("Attachment")
		anchor.Name = "PromptAnchor"
		anchor.Position = Vector3.new(0, -(portalPart :: BasePart).Size.Y / 2 + 2, 0)
		anchor.Parent = portalPart
		prompt.Parent = anchor
		prompt.Triggered:Connect(function(player)
			if (player:GetAttribute("Job") or "") == "" then
				notify(player, "먼저 길드에서 전직하세요", "warn")
				return
			end
			-- 12-11 마을 서버면 던전 서버로 옮겨 간다(ServerService). 스튜디오·던전 서버 광장이면 이 서버 1층으로
			if Floor1Service.onGate and Floor1Service.onGate(player) then
				return
			end
			Floor1Service.enter(player)
		end)
	end

	-- 덫 밟기 검사
	task.spawn(function()
		local radius = Monsters.TRAP.radius
		while true do
			task.wait(0.1)
			local traps = CollectionService:GetTagged("GoblinTrap") -- 1층·2층 고블린 덫 전부
			if #traps > 0 then
				for _, player in Players:GetPlayers() do
					local root = playerRoot(player)
					if root and root.Position.Y > -200 then
						local feet = root.Position
						for _, trap in traps do
							if trap.Parent and trap:IsA("BasePart") then
								local d = Vector3.new(trap.Position.X - feet.X, 0, trap.Position.Z - feet.Z).Magnitude
								if d <= radius and math.abs(trap.Position.Y - feet.Y) < 6 then
									triggerTrap(trap, player)
								end
							end
						end
					end
				end
			end
		end
	end)
end

return Floor1Service
