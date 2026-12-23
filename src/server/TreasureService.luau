-- 희귀 보물 13종 (12-04, 형태만). 기준·설계 구분은 Config/Treasures 머리말
--   판마다 보물 장소(필드 8곳·균열 5곳)에 처음 들어설 때 자리 수(필드 3~5·균열 1~2)를 정하고, 자리마다 등급 확률로 나타난다.
--   필드 자리는 시간을 두고 플레이어 둘레 땅 위에 하나씩, 균열 자리는 수호자 방이 아닌 방 안에.
--   줍기 → 가방(d.items) · 이번 판 파밍물(쓰러지면 떨굼, DungeonRun) · 상점에서 팔기(ShopService)
--   필드 보물 자리의 5%는 미믹(상자로 위장, 열면 깨어나고 잡으면 그 자리 보물을 떨굼)
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Treasures = require(ReplicatedStorage.Shared.Config.Treasures)
local Floor9 = require(ReplicatedStorage.Shared.Config.Floor9)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local StatCalc = require(ReplicatedStorage.Shared.StatCalc)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local DungeonRun = require(script.Parent.DungeonRunService)
local RiftService = require(script.Parent.RiftService)
local MonsterService = require(script.Parent.MonsterService)

local TreasureService = {}
local folder: Folder
local mimicDrop: { [any]: string } = {} -- 깨어난 미믹 → 떨굴 보물 id

local function rootOf(p: Player): BasePart?
	local ch = p.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function notify(p: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(p, text, kind)
end

function TreasureService.syncAttrs(p: Player)
	local d = PlayerData.get(p)
	local n, value = Treasures.count(d and d.items)
	p:SetAttribute("TreasureCount", n)
	p:SetAttribute("TreasureValue", value)
end

-- 지금 있는 보물 장소(Treasures.PLACES 키) 또는 nil
local function placeOf(p: Player, run): string?
	local rt = p:GetAttribute("RiftType")
	if rt then
		return if Treasures.PLACES[rt] then rt else nil
	end
	local r = rootOf(p)
	if not r then
		return nil
	end
	local f = p:GetAttribute("RunFloor")
	if f == 1 then
		return "F1"
	elseif f == 2 then
		return if run.region == "W" then "F2W" else nil
	elseif f == 5 then
		return "F5"
	elseif f == 6 then
		return if p:GetAttribute("Floor6Island") == "DOOM" then "F6DOOM" else nil
	elseif f == 7 then
		return if run.region == "ICE" then "F7ICE" else nil
	elseif f == 8 then
		return "F8"
	elseif f == 9 then
		return if Floor9.hiddenAt(r.Position) == "PRIME" then "F9PRIME" else nil
	elseif f == 10 then
		return "F10"
	end
	return nil
end
TreasureService.placeOf = placeOf

---------------------------------------------------------------- 자리 찾기
local function excludeList(): { Instance }
	local ex = { folder }
	for _, q in Players:GetPlayers() do
		if q.Character then
			table.insert(ex, q.Character)
		end
	end
	for _, name in { "Monsters", "CombatFX", "DroppedLoot", "EssenceOrbs" } do
		local f = Workspace:FindFirstChild(name)
		if f then
			table.insert(ex, f)
		end
	end
	return ex
end

-- 이 자리가 비어 있나(벽·기둥 속이 아닌지)
local function clearAt(pos: Vector3, ex: { Instance }): boolean
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = ex
	op.RespectCanCollide = true
	return #Workspace:GetPartBoundsInRadius(pos + Vector3.new(0, 2.6, 0), 1.6, op) == 0
end

-- 지형(Terrain) 바위 속이 아닌지: 발 위 4 스터드 칸이 비었나(1층 수정동굴은 지형 동굴)
local function terrainAir(pos: Vector3): boolean
	local c = pos + Vector3.new(0, 4, 0)
	local lo = Vector3.new(math.floor(c.X / 4) * 4, math.floor(c.Y / 4) * 4, math.floor(c.Z / 4) * 4)
	local mats, occ = Workspace.Terrain:ReadVoxels(Region3.new(lo, lo + Vector3.new(4, 4, 4)), 4)
	local o = occ[1] and occ[1][1] and occ[1][1][1]
	local m = mats[1] and mats[1][1] and mats[1][1][1]
	return not (o and o > 0.5 and m ~= Enum.Material.Air and m ~= Enum.Material.Water)
end

-- 플레이어 둘레 minD~maxD 의 걸을 수 있는 땅(높이 차 18 이내, 위가 트인 곳)
local function groundSpot(p: Player, minD: number, maxD: number): Vector3?
	local r = rootOf(p)
	if not r then
		return nil
	end
	local ex = excludeList()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ex
	params.RespectCanCollide = true
	local feet = r.Position.Y - 3
	for _ = 1, 30 do
		local a = math.random() * math.pi * 2
		local d = minD + math.random() * (maxD - minD)
		local at = r.Position + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		local hit = Workspace:Raycast(Vector3.new(at.X, feet + 14, at.Z), Vector3.new(0, -40, 0), params)
		if hit and hit.Normal.Y > 0.75 and math.abs(hit.Position.Y - feet) < 18 and hit.Material ~= Enum.Material.Neon and hit.Material ~= Enum.Material.Water then
			local up = Workspace:Raycast(hit.Position + Vector3.new(0, 0.4, 0), Vector3.new(0, 7, 0), params)
			if not up and clearAt(hit.Position, ex) and terrainAir(hit.Position) then
				return hit.Position
			end
		end
	end
	return nil
end

-- 균열 방 안의 빈 자리
local function roomSpot(room): Vector3?
	local ex = excludeList()
	for _ = 1, 12 do
		local pos = room.c + Vector3.new((math.random() - 0.5) * room.w * 0.6, 0, (math.random() - 0.5) * room.l * 0.6)
		if clearAt(pos, ex) then
			return pos
		end
	end
	return nil
end

---------------------------------------------------------------- 보물 모습(형태만)
local function part(parent: Instance, props): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function buildLook(m: Model, t, base: CFrame): BasePart
	local c = t.color
	local glass = Enum.Material.Glass
	local shape = t.shape
	if shape == "crystal" then
		local main = part(m, { Name = "Main", Size = Vector3.new(0.7, 1.8, 0.7), CFrame = base * CFrame.new(0, 0.9, 0) * CFrame.Angles(0, 0.4, 0.15), Color = c, Material = glass, Transparency = 0.15 })
		part(m, { Name = "Side", Size = Vector3.new(0.5, 1.2, 0.5), CFrame = base * CFrame.new(0.5, 0.6, 0.2) * CFrame.Angles(0.2, 0, -0.5), Color = c, Material = glass, Transparency = 0.15 })
		part(m, { Name = "Side", Size = Vector3.new(0.45, 1.0, 0.45), CFrame = base * CFrame.new(-0.45, 0.5, -0.2) * CFrame.Angles(-0.2, 0, 0.5), Color = c, Material = glass, Transparency = 0.15 })
		return main
	elseif shape == "shard" then
		return part(m, { Name = "Main", Shape = Enum.PartType.Wedge, Size = Vector3.new(0.4, 1.6, 0.9), CFrame = base * CFrame.new(0, 0.8, 0) * CFrame.Angles(0.2, 0.6, 0.25), Color = c, Material = glass, Transparency = 0.1 })
	elseif shape == "flask" then
		local main = part(m, { Name = "Main", Shape = Enum.PartType.Ball, Size = Vector3.new(1.1, 1.1, 1.1), CFrame = base * CFrame.new(0, 0.6, 0), Color = c, Material = Enum.Material.Metal, Reflectance = 0.4 })
		part(m, { Name = "Neck", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 0.35, 0.35), CFrame = base * CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(200, 210, 230), Material = glass, Transparency = 0.3 })
		return main
	elseif shape == "rose" then
		local main = part(m, { Name = "Main", Size = Vector3.new(0.5, 0.5, 0.5), CFrame = base * CFrame.new(0, 0.4, 0), Color = c, Material = Enum.Material.Sandstone })
		for k = 1, 5 do
			local a = k / 5 * math.pi * 2
			part(m, { Name = "Petal", Size = Vector3.new(0.7, 0.1, 0.45), CFrame = base * CFrame.new(math.cos(a) * 0.35, 0.45, math.sin(a) * 0.35) * CFrame.Angles(0, -a, 0.5), Color = c, Material = Enum.Material.Sandstone })
		end
		return main
	elseif shape == "heart" then
		local main = part(m, { Name = "Main", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), CFrame = base * CFrame.new(-0.25, 0.75, 0), Color = c, Material = Enum.Material.Basalt })
		part(m, { Name = "Lobe", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), CFrame = base * CFrame.new(0.25, 0.75, 0), Color = c, Material = Enum.Material.Basalt })
		part(m, { Name = "Tip", Shape = Enum.PartType.Wedge, Size = Vector3.new(0.3, 0.6, 1.0), CFrame = base * CFrame.new(0, 0.3, 0) * CFrame.Angles(math.pi, 0, 0), Color = c, Material = Enum.Material.Basalt })
		return main
	elseif shape == "drop" then
		return part(m, { Name = "Main", Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 1.0, 0.8), CFrame = base * CFrame.new(0, 0.6, 0), Color = c, Material = glass, Transparency = 0.2 })
	end
	-- pile
	return part(m, { Name = "Main", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 0.6, 1.6), CFrame = base * CFrame.new(0, 0.25, 0), Color = c, Material = Enum.Material.Foil })
end

local function buildChest(m: Model, base: CFrame): BasePart
	local wood = Color3.fromRGB(120, 84, 50)
	local main = part(m, { Name = "Main", Size = Vector3.new(2.4, 1.4, 1.6), CFrame = base * CFrame.new(0, 0.7, 0), Color = wood, Material = Enum.Material.WoodPlanks })
	part(m, { Name = "Lid", Size = Vector3.new(2.5, 0.5, 1.7), CFrame = base * CFrame.new(0, 1.6, 0), Color = Color3.fromRGB(96, 66, 40), Material = Enum.Material.WoodPlanks })
	part(m, { Name = "Band", Size = Vector3.new(2.55, 0.2, 1.75), CFrame = base * CFrame.new(0, 1.0, 0), Color = Color3.fromRGB(200, 170, 80), Material = Enum.Material.Metal })
	part(m, { Name = "Lock", Size = Vector3.new(0.3, 0.4, 0.2), CFrame = base * CFrame.new(0, 1.2, -0.85), Color = Color3.fromRGB(220, 190, 90), Material = Enum.Material.Metal })
	return main
end

-- 보물(또는 미믹 상자) 하나. life = 남는 시간(nil 이면 부모와 함께 사라질 때까지)
local function spawnTreasure(t, pos: Vector3, mimic: boolean, parent: Instance, life: number?): Model
	local tier = Treasures.TIER[t.tier]
	local m = Instance.new("Model")
	m.Name = if mimic then "TreasureChest" else "Treasure"
	m:SetAttribute("TreasureId", t.id)
	local base = CFrame.new(pos) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local main = if mimic then buildChest(m, base) else buildLook(m, t, base)
	m.PrimaryPart = main
	-- 반짝임(원작: 가까이 가면 보인다는 설계) — 작은 빛 + 반짝이
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = tier.color, if t.tier == "common" then 7 else 10, 0.9, false
	l.Parent = main
	local sp = Instance.new("ParticleEmitter")
	sp.Name = "Glint"
	sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sp.Color = ColorSequence.new(tier.color)
	sp.LightEmission = 1
	sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	sp.Lifetime = NumberRange.new(0.6, 1.1)
	sp.Rate = if t.tier == "common" then 3 else 6
	sp.Speed = NumberRange.new(0.5, 1.2)
	sp.SpreadAngle = Vector2.new(180, 180)
	sp.Parent = main
	-- 표시(가까이 가면, 감지하는 사람은 멀리서도 — 클라이언트 TreasureClient 가 켠다)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Mark"
	bb.Size = UDim2.fromOffset(110, 20)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Enabled = false
	bb.Parent = main
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundTransparency = 1
	tl.Text = "✦ 희귀 보물"
	tl.TextColor3 = tier.color
	tl.TextStrokeTransparency = 0.4
	tl.Font = Enum.Font.GothamBold
	tl.TextSize = 13
	tl.Parent = bb
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = if mimic then "열기" else "줍기"
	pr.ObjectText = if mimic then "상자" else "희귀 보물"
	pr.HoldDuration = 0 -- 12-23 톡 눌러도 바로 줍기
	pr.MaxActivationDistance = 8
	pr.RequiresLineOfSight = false
	pr.Parent = main
	pr.Triggered:Connect(function(p)
		if not m.Parent or m:GetAttribute("Taken") then
			return
		end
		m:SetAttribute("Taken", true)
		local at = main.Position
		m:Destroy()
		if mimic then -- 미믹(원작: 상자 형태의 희귀종)이 깨어난다
			local rec = MonsterService.spawn("Mimic", at + Vector3.new(0, 1.5, 0), false)
			if rec then
				mimicDrop[rec] = t.id
				for _, q in Players:GetPlayers() do
					local qr = rootOf(q)
					if qr and (qr.Position - at).Magnitude < 60 then
						Remotes.CombatEvent:FireClient(q, { t = "note", text = "미믹!" })
					end
				end
			end
			return
		end
		PlayerData.update(p, function(d)
			d.items = d.items or {}
			d.items[t.id] = (d.items[t.id] or 0) + 1
		end)
		notify(p, string.format("희귀 보물 · %s (%s)", t.name, tier.name), "reward")
		require(script.Parent.DailyService).bump(p, "treasure", 1) -- 12-19 오늘의 목표
		TreasureService.syncAttrs(p)
	end)
	if not mimic then
		TweenService:Create(main, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { CFrame = main.CFrame + Vector3.new(0, 0.35, 0) }):Play()
	end
	CollectionService:AddTag(m, "Treasure")
	m.Parent = parent
	if life then
		task.delay(life, function()
			if m.Parent then
				m:Destroy()
			end
		end)
	end
	return m
end

-- 개발·떨굼: 이 자리에 보물 하나(미믹이면 상자)
function TreasureService.spawnAt(id: string, pos: Vector3, mimic: boolean?): Model?
	local t = Treasures.list[id]
	if not t then
		return nil
	end
	return spawnTreasure(t, pos, mimic == true, folder, Treasures.LIFE)
end

---------------------------------------------------------------- 장소에 들어설 때
local function startPlace(p: Player, run, place: string)
	local def = Treasures.PLACES[place]
	local t = Treasures.list[Treasures.byPlace[place]]
	if not def or not t then
		return
	end
	local chance = Treasures.TIER[t.tier].chance * (run.treasureMult or 1)
	if def.rift then
		local inst = RiftService.instanceOf(p)
		if not inst or not inst.rooms then
			return
		end
		local rooms = {}
		for i = 1, #inst.rooms - 1 do
			table.insert(rooms, inst.rooms[i])
		end
		for _ = 1, math.random(Treasures.RIFT_SPOTS[1], Treasures.RIFT_SPOTS[2]) do
			if #rooms > 0 and math.random() < chance then
				local room = table.remove(rooms, math.random(#rooms))
				local pos = roomSpot(room)
				if pos then
					spawnTreasure(t, pos, false, inst.folder or folder, nil)
				end
			end
		end
		return
	end
	local n = math.random(Treasures.FIELD_SPOTS[1], Treasures.FIELD_SPOTS[2])
	local at = 6
	for _ = 1, n do
		at += math.random(20, 45)
		if math.random() < chance then
			local mimic = math.random() < Treasures.MIMIC
			task.delay(at, function()
				if p.Parent and DungeonRun.get(p) == run and placeOf(p, run) == place then
					local pos = groundSpot(p, 35, 110)
					if pos then
						spawnTreasure(t, pos, mimic, folder, Treasures.LIFE)
					end
				end
			end)
		end
	end
end

-- 감지 거리: 감지 종족·「도굴꾼의 감」·[심연의 눈] 80, 후각·육감 30 이상 50, 그 밖 0
local function senseOf(p: Player): number
	local d = PlayerData.get(p)
	if not d then
		return 0
	end
	local race = Races.list[d.race or ""]
	if (race and race.bonus.detect == 1) or (d.skills and (d.skills.R_Grave or 0) > 0) or p:GetAttribute("AbyssEye") then
		return Treasures.SENSE_SPECIAL_RANGE
	end
	local tot = StatCalc.totals(d)
	if math.max(tot.smell or 0, tot.sixth or 0) >= Treasures.SENSE_STAT then
		return Treasures.SENSE_STAT_RANGE
	end
	return 0
end

function TreasureService.start()
	folder = Instance.new("Folder")
	folder.Name = "Treasures"
	folder.Parent = Workspace
	DungeonRun.dropTreasure = function(id: string, pos: Vector3)
		local t = Treasures.list[id]
		if t then
			spawnTreasure(t, pos, false, folder, 120)
		end
	end
	table.insert(MonsterService.killListeners, function(rec)
		local id = mimicDrop[rec]
		if id then
			mimicDrop[rec] = nil
			local t = Treasures.list[id]
			if t and rec.root then
				spawnTreasure(t, rec.root.Position - Vector3.new(0, 1.5, 0), false, folder, Treasures.LIFE)
			end
		end
	end)
	Players.PlayerAdded:Connect(function(p)
		task.delay(3, function()
			if p.Parent then
				TreasureService.syncAttrs(p)
			end
		end)
	end)
	for _, p in Players:GetPlayers() do
		TreasureService.syncAttrs(p)
	end
	task.spawn(function()
		local tick = 0
		while true do
			task.wait(1)
			tick += 1
			for _, p in Players:GetPlayers() do
				local ok, err = pcall(function()
					local run = DungeonRun.get(p)
					if run then
						run.tPlaces = run.tPlaces or {}
						local place = placeOf(p, run)
						if place and not run.tPlaces[place] then
							run.tPlaces[place] = true
							startPlace(p, run, place)
						end
					end
					if tick % 3 == 0 then
						p:SetAttribute("TreasureSense", senseOf(p))
					end
				end)
				if not ok then
					warn("[TreasureService] " .. tostring(err))
				end
			end
			for rec in mimicDrop do -- 잡히지 않고 사라진 미믹(층을 다시 만들 때 등)
				if not rec.model or not rec.model.Parent then
					mimicDrop[rec] = nil
				end
			end
		end
	end)
end

return TreasureService
