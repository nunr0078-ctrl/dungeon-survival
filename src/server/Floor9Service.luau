-- 9층 별무덤 (원작 근거·설계 구분은 Config/Floor9.luau 머리말) — 12-03 형태만(지형·효과·부품은 나중에 다시)
--   8층 균열 클리어 포탈(9층으로) → 태고의 땅 남쪽 도착 → 서 옛바위 초원(바이욘·정령의 문) / 북 맹독 용암지(포펜시스·독 웅덩이)
--   / 동 꿈결 폭포(꿈꾸는 연못·드라이즌·홉피시) / 남 용골산(본 드래곤·좀비 로드) / 가운데 태고의 땅(태고의 제단 → 태고룡, 10층 포탈)
--   [운석](원작): 붉은 빛 반경 50m → 중심 5m 즉사·바깥 고정 피해 → 크레이터에 벼락 → 기가제르오스
-- 플레이어 속성(클라이언트가 씀): Floor9Field(ANCIENT·OLDROCK·VENOM·DREAM·BONE)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor9 = require(ReplicatedStorage.Shared.Config.Floor9)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MonsterService = require(script.Parent.MonsterService)
local CombatService = require(script.Parent.CombatService)
local DungeonRun = require(script.Parent.DungeonRunService)
local RiftService = require(script.Parent.RiftService)
local Gen5 = require(script.Parent.Floor5Generator)

local Floor9Service = {}
Floor9Service.land = nil :: any
Floor9Service.onTenth = nil :: ((Player) -> boolean)? -- 10층(심연)이 생기면 연결
local part = Gen5.part
local O = Floor9.ORIGIN
local generation = 0
local state: { [Player]: any } = {}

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

local function glow(parent: Instance, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
	return l
end

local function prompt(parent: Instance, action: string, object: string, hold: number): ProximityPrompt
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = action
	pr.ObjectText = object
	pr.HoldDuration = hold
	pr.MaxActivationDistance = 12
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
Floor9Service.teleport = teleport

local function fxAll(ev)
	Remotes.CombatEvent:FireAllClients(ev)
end

local function playersIn(field: string?): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		local r = rootOf(p)
		if r and Floor9.contains(r.Position) and (not field or Floor9.fieldAt(r.Position) == field) then
			table.insert(out, p)
		end
	end
	return out
end

local function setHp(rec, hp: number)
	rec.hp = math.clamp(hp, 1, rec.def.hp)
	rec.hum.Health = rec.hp
	rec.fill.Size = UDim2.fromScale(math.clamp(rec.hp / rec.def.hp, 0, 1), 1)
	rec.model:SetAttribute("Hp", rec.hp)
end

---------------------------------------------------------------- 지형(형태만)
local GROUND = Color3.fromRGB(44, 42, 52)
local ROCK = Color3.fromRGB(70, 68, 76)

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

local function randomIn(rng: Random, f, margin: number): Vector3
	local c = O + f.c
	if f.r then
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(0, f.r - margin)
		return c + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
	end
	return c + Vector3.new(rng:NextNumber(-f.hx + margin, f.hx - margin), 0, rng:NextNumber(-f.hz + margin, f.hz - margin))
end

local function build(rng: Random)
	local old = Workspace:FindFirstChild("Floor9")
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "Floor9"
	local B = Floor9.BOX
	local land = { folder = f, hazards = {}, packs = {} }
	part(f, { Name = "Ground", Size = Vector3.new(B.hx * 2, 4, B.hz * 2), CFrame = CFrame.new(O + Vector3.new(0, -2, 0)), Color = GROUND, Material = Enum.Material.Slate })
	for _, d in { { Vector3.new(0, 0, -B.hz), Vector3.new(B.hx * 2 + 20, 120, 10) }, { Vector3.new(0, 0, B.hz), Vector3.new(B.hx * 2 + 20, 120, 10) },
		{ Vector3.new(-B.hx, 0, 0), Vector3.new(10, 120, B.hz * 2 + 20) }, { Vector3.new(B.hx, 0, 0), Vector3.new(10, 120, B.hz * 2 + 20) } } do
		part(f, { Name = "Edge", Size = d[2], CFrame = CFrame.new(O + d[1] + Vector3.new(0, 40, 0)), Color = ROCK, Material = Enum.Material.Slate, Transparency = 0.3 })
	end
	-- 하늘의 별(무덤): 높이 떠 있는 빛 점(형태만)
	for _ = 1, 40 do
		local at = O + Vector3.new(rng:NextNumber(-B.hx, B.hx), rng:NextNumber(140, 220), rng:NextNumber(-B.hz, B.hz))
		local st = part(f, { Name = "Star", Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), CFrame = CFrame.new(at), Color = Color3.fromRGB(230, 230, 255), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
		if rng:NextNumber() < 0.2 then
			glow(st, Color3.fromRGB(200, 200, 255), 60, 0.5)
		end
	end
	-- 태고의 땅: 옛 크레이터들 + 가운데 태고의 제단(설계) + 북쪽 끝 10층 포탈(설계)
	local A = Floor9.FIELDS.ANCIENT
	for _ = 1, 6 do
		local at = randomIn(rng, A, 30)
		part(f, { Name = "Crater", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 26, 26), CFrame = CFrame.new(at + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(30, 26, 30), Material = Enum.Material.Basalt })
	end
	local altarAt = O + Floor9.ALTAR_AT
	part(f, { Name = "AltarDais", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 30, 30), CFrame = CFrame.new(altarAt + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(90, 80, 70), Material = Enum.Material.Slate })
	local altar = part(f, { Name = "AncientAltar", Size = Vector3.new(8, 4, 6), CFrame = CFrame.new(altarAt + Vector3.new(0, 4, 0)), Color = Color3.fromRGB(110, 96, 80), Material = Enum.Material.Slate })
	land.sockets = {}
	for k = 1, Floor9.SUMMON_KILLS do
		local sk = part(f, { Name = "Socket", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), CFrame = CFrame.new(altarAt + Vector3.new((k - 2) * 2.6, 6.8, 0)), Color = Color3.fromRGB(50, 50, 60), Material = Enum.Material.Glass, CanCollide = false })
		table.insert(land.sockets, sk)
	end
	land.altar = altar
	land.altarPrompt = prompt(altar, "태고룡 깨우기", "태고의 제단", 2)
	land.altarPrompt.Enabled = false
	-- 10층 포탈 비석
	local tAt = O + Floor9.TENTH_AT
	local s = part(f, { Name = "TenthStele", Size = Vector3.new(7, 12, 1.6), CFrame = CFrame.new(tAt + Vector3.new(0, 6, 0)), Color = Color3.fromRGB(30, 26, 40), Material = Enum.Material.Slate })
	local rune = part(f, { Name = "Rune", Size = Vector3.new(4.6, 8, 0.2), CFrame = s.CFrame * CFrame.new(0, 0.4, -0.85), Color = Color3.fromRGB(150, 110, 255), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
	glow(rune, Color3.fromRGB(150, 110, 255), 18, 1.2)
	land.tenthPrompt = prompt(s, "들어가기", "10층 · 심연", 0.5)
	DungeonRun.addWaitPrompt(s)
	-- 도착 비석
	local arr = O + Floor9.ARRIVE
	local s2 = part(f, { Name = "ArriveStele", Size = Vector3.new(7, 12, 1.6), CFrame = CFrame.new(arr + Vector3.new(0, 6, 8)), Color = Color3.fromRGB(60, 56, 70), Material = Enum.Material.Slate })
	DungeonRun.addWaitPrompt(s2)
	land.start = CFrame.lookAt(arr + Vector3.new(0, 4, 0), O + Vector3.new(0, 4, 0))
	-- 9층 균열(지옥성) 틈: 태고의 땅 서쪽(설계 자리)
	local rAt = O + Floor9.RIFT_AT
	land.crack = part(f, { Name = "RiftCrack", Size = Vector3.new(1.2, 16, 7), CFrame = CFrame.new(rAt + Vector3.new(0, 9, 0)) * CFrame.Angles(0, math.rad(-20), 0), Color = Color3.fromRGB(255, 70, 40), Material = Enum.Material.Neon, Transparency = 0.15 })
	glow(land.crack, Color3.fromRGB(255, 90, 60), 26, 1.4)
	land.riftPrompt = prompt(land.crack, "들어가기", "균열", 0.6)
	land.riftPrompt.Enabled = false

	-- 옛바위 초원: 선돌 + 정령의 문(히든 필드 이터널 홀, Floor9Hidden)
	local W = Floor9.FIELDS.OLDROCK
	part(f, { Name = "Grass", Size = Vector3.new(W.hx * 2, 0.4, W.hz * 2), CFrame = CFrame.new(O + W.c + Vector3.new(0, 0.2, 0)), Color = Color3.fromRGB(70, 92, 60), Material = Enum.Material.Grass })
	for _ = 1, 22 do
		local at = randomIn(rng, W, 12)
		part(f, { Name = "Menhir", Size = Vector3.new(rng:NextNumber(3, 6), rng:NextNumber(8, 20), rng:NextNumber(3, 5)), CFrame = CFrame.new(at + Vector3.new(0, 5, 0)) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), rng:NextNumber(0, 3), 0), Color = ROCK, Material = Enum.Material.Slate })
	end
	local gateAt = O + W.c + Vector3.new(-120, 0, -80)
	for _, sx in { -1, 1 } do
		part(f, { Name = "SpiritGatePillar", Size = Vector3.new(3, 18, 3), CFrame = CFrame.new(gateAt + Vector3.new(sx * 6, 9, 0)), Color = Color3.fromRGB(120, 120, 140), Material = Enum.Material.Slate })
	end
	part(f, { Name = "SpiritGateTop", Size = Vector3.new(16, 3, 3), CFrame = CFrame.new(gateAt + Vector3.new(0, 19, 0)), Color = Color3.fromRGB(120, 120, 140), Material = Enum.Material.Slate })
	local veil = part(f, { Name = "SpiritGate", Size = Vector3.new(9, 16, 0.6), CFrame = CFrame.new(gateAt + Vector3.new(0, 8.5, 0)), Color = Color3.fromRGB(120, 230, 210), Material = Enum.Material.Neon, Transparency = 0.4, CanCollide = false })
	glow(veil, Color3.fromRGB(120, 230, 210), 24, 1.4)
	land.spiritGate = veil

	-- 맹독 용암지: 독 용암 웅덩이(밟으면 타고 중독, 설계)
	local N = Floor9.FIELDS.VENOM
	for _ = 1, 9 do
		local at = randomIn(rng, N, 20)
		local r = rng:NextNumber(8, 14)
		local pool = part(f, { Name = "VenomLava", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, r * 2, r * 2), CFrame = CFrame.new(at + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(150, 220, 40), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
		glow(pool, Color3.fromRGB(150, 220, 40), 20, 1)
		table.insert(land.hazards, { pos = at, r = r })
	end
	for _ = 1, 14 do
		local at = randomIn(rng, N, 10)
		part(f, { Name = "Basalt", Size = Vector3.new(rng:NextNumber(5, 10), rng:NextNumber(4, 12), rng:NextNumber(5, 10)), CFrame = CFrame.new(at + Vector3.new(0, 3, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = Color3.fromRGB(40, 44, 30), Material = Enum.Material.Basalt })
	end

	-- 꿈결 폭포: 동쪽 절벽에서 떨어지는 폭포 + 꿈꾸는 연못(드라이즌)
	local E = Floor9.FIELDS.DREAM
	local pond = O + E.c + Vector3.new(90, 0, 0)
	land.pond = pond
	part(f, { Name = "DreamPond", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, Floor9.DREAM_POND.r * 2, Floor9.DREAM_POND.r * 2), CFrame = CFrame.new(pond + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(130, 110, 200), Material = Enum.Material.Glass, Transparency = 0.25, CanCollide = false })
	part(f, { Name = "Cliff", Size = Vector3.new(20, 90, 140), CFrame = CFrame.new(O + E.c + Vector3.new(E.hx - 10, 45, 0)), Color = ROCK, Material = Enum.Material.Slate })
	local fall = part(f, { Name = "Waterfall", Size = Vector3.new(2, 86, 30), CFrame = CFrame.new(O + E.c + Vector3.new(E.hx - 21, 43, 0)), Color = Color3.fromRGB(170, 160, 240), Material = Enum.Material.Neon, Transparency = 0.5, CanCollide = false })
	glow(fall, Color3.fromRGB(170, 160, 240), 40, 1)
	for _ = 1, 12 do
		local at = randomIn(rng, E, 14)
		part(f, { Name = "DreamFlower", Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), CFrame = CFrame.new(at + Vector3.new(0, 1, 0)), Color = Color3.fromRGB(220, 170, 255), Material = Enum.Material.Neon, CanCollide = false })
	end

	-- 용골산: 거대한 뼈(갈비뼈·두개골) + 본 드래곤 자리
	local S = Floor9.FIELDS.BONE
	for k = 1, 8 do
		local z = O.Z + S.c.Z - 120 + k * 26
		for _, sx in { -1, 1 } do
			part(f, { Name = "Rib", Size = Vector3.new(4, 40, 4), CFrame = CFrame.new(O.X + S.c.X + sx * 40, 16, z) * CFrame.Angles(0, 0, sx * 0.5), Color = Color3.fromRGB(214, 206, 186), Material = Enum.Material.SmoothPlastic })
		end
	end
	part(f, { Name = "Skull", Shape = Enum.PartType.Ball, Size = Vector3.new(40, 40, 40), CFrame = CFrame.new(O + S.c + Vector3.new(-150, 8, 120)), Color = Color3.fromRGB(214, 206, 186), Material = Enum.Material.SmoothPlastic })
	land.boneArena = O + S.c + Vector3.new(0, 0, 120)
	f.Parent = Workspace
	return land
end

---------------------------------------------------------------- 몬스터
local function spawnPack(land, field: string, at: Vector3, comp, gen: number)
	local rng = Random.new()
	local ids = rollPack(rng, comp)
	local entries = {}
	for _, id in ids do
		table.insert(entries, { id = id, pos = at + Vector3.new(rng:NextNumber(-10, 10), 2, rng:NextNumber(-10, 10)) })
	end
	MonsterService.spawnMixed(entries, function()
		task.delay(50, function() -- 다 잡히면 잠시 뒤 다시(설계, 12-10: 90 → 50초)
			if generation == gen then
				spawnPack(land, field, at, comp, gen)
			end
		end)
	end, { noNav = true })
end

local bosses: { [string]: any } = {}

local startDrizen, startBoneDragon, startPrimordial -- 아래

local function spawnBoss(land, key: string, id: string, at: Vector3, gen: number)
	local rec = MonsterService.spawn(id, at, false)
	if not rec then
		return
	end
	rec.home = at
	rec.floor9 = key
	bosses[key] = rec
	if key == "DRIZEN" then
		task.spawn(startDrizen, land, rec, gen)
	elseif key == "BONE" then
		task.spawn(startBoneDragon, land, rec, gen)
	elseif key == "PRIMORDIAL" then
		task.spawn(startPrimordial, land, rec, gen)
	end
	return rec
end

local function populate(land, gen: number)
	local rng = Random.new()
	for field, cfg in Floor9.PACKS do
		local f = Floor9.FIELDS[field]
		for k = 1, cfg.count do
			local at = randomIn(rng, f, 30)
			if field == "DREAM" and flat(at, land.pond) < Floor9.DREAM_POND.r + 10 then
				at += Vector3.new(-60, 0, 0)
			end
			spawnPack(land, field, at, cfg.comp[(k - 1) % #cfg.comp + 1], gen)
		end
	end
	spawnBoss(land, "DRIZEN", "Drizen", land.pond, gen)
	spawnBoss(land, "BONE", "BoneDragon", land.boneArena, gen)
end

---------------------------------------------------------------- 특수 보스 패턴(원작 이름, 수치는 설계)
-- 드라이즌: [꿈꾸는 연못] 안에서는 모든 피해·해로운 효과 무효 → 밖으로 끌어내야 한다
startDrizen = function(land, rec, gen)
	local R = Floor9.DREAM_POND.r
	local wasIn = nil
	while not rec.dead and generation == gen do
		task.wait(0.25)
		local inPond = flat(rec.root.Position, land.pond) <= R
		rec.immune = inPond
		if inPond then
			rec.status = {} -- 해로운 효과 무효(원작)
		end
		if inPond ~= wasIn then
			wasIn = inPond
			for _, p in playersIn("DREAM") do
				Remotes.CombatEvent:FireClient(p, { t = "note", text = if inPond then "꿈꾸는 연못 · 피해 무효" else "드라이즌이 연못을 벗어났다" })
			end
		end
	end
	rec.immune = nil
end

-- 본 드래곤: 3페이즈 전까지 마법 100% 면역, 드러난 뼈 부위를 부수면 생명력 10% 감소(원작) / [본 브레스](원작 이름)
startBoneDragon = function(land, rec, gen)
	local BONEC = Color3.fromRGB(230, 220, 196)
	local phase = 1
	rec.magicImmune = true
	local offsets = { Vector3.new(-10, 2, 4), Vector3.new(10, 2, 4), Vector3.new(0, 1, 14) }
	local parts = {}
	for k, o in offsets do
		local pr = MonsterService.spawn("BonePart", rec.root.Position + o, false)
		if pr then
			parts[k] = { rec = pr, off = o, counted = false }
		end
	end
	local nextBreath, nextZombie = os.clock() + 10, math.huge
	local zombies = {}
	while not rec.dead and generation == gen do
		task.wait(0.25)
		local now = os.clock()
		-- 부위가 몸을 따라다닌다
		for _, pt in parts do
			if not pt.rec.dead then
				pt.rec.model:PivotTo(rec.root.CFrame * CFrame.new(pt.off))
			elseif not pt.counted then
				pt.counted = true
				local cut = rec.def.hp * 0.1
				if rec.hp - cut <= 1 then
					MonsterService.damage(rec, rec.hp + 1, nil, false)
				else
					setHp(rec, rec.hp - cut)
				end
				fxAll({ t = "burst", pos = rec.root.Position, r = 10, color = BONEC, dur = 0.6 })
				for _, p in playersIn("BONE") do
					Remotes.CombatEvent:FireClient(p, { t = "note", text = "부위 파괴 · 생명력 −10%" })
				end
			end
		end
		local frac = rec.hp / rec.def.hp
		local who = playersIn("BONE")
		if phase == 1 and frac <= 0.66 then
			phase = 2
			nextZombie = now
			for _, p in who do
				Remotes.CombatEvent:FireClient(p, { t = "note", text = "본 드래곤 · 2페이즈" })
			end
		elseif phase == 2 and frac <= 0.33 then
			phase = 3
			rec.magicImmune = nil -- 3페이즈: 마법이 통한다(원작)
			for _, p in who do
				Remotes.CombatEvent:FireClient(p, { t = "note", text = "본 드래곤 · 마법 면역 해제" })
			end
		end
		if #who == 0 then
			continue
		end
		if phase >= 2 and now >= nextZombie then -- 좀비 로드를 일으킨다(설계)
			nextZombie = now + 25
			for i = #zombies, 1, -1 do
				if zombies[i].dead then
					table.remove(zombies, i)
				end
			end
			for k = 1, math.min(2, 4 - #zombies) do
				local a = k * math.pi
				local z = MonsterService.spawn("ZombieLord", rec.root.Position + Vector3.new(math.cos(a) * 14, 0, math.sin(a) * 14), false)
				if z then
					table.insert(zombies, z)
				end
			end
		end
		if now >= nextBreath and not rec.attacking then -- [본 브레스]
			nextBreath = now + (if phase == 3 then 11 else 14)
			local tr = rootOf(who[math.random(#who)])
			if tr then
				rec.attacking = true
				rec.hum:MoveTo(rec.root.Position)
				local c = rec.root.Position
				local look = Vector3.new(tr.Position.X - c.X, 0, tr.Position.Z - c.Z)
				look = if look.Magnitude > 0.1 then look.Unit else Vector3.new(0, 0, -1)
				rec.root.CFrame = CFrame.lookAt(c, c + look)
				for _, p in who do
					Remotes.CombatEvent:FireClient(p, { t = "note", text = "본 브레스" })
				end
				local RANGE, HALF = 60, math.rad(32)
				for d = 12, RANGE, 12 do
					for k = -2, 2 do
						local g = c + (CFrame.Angles(0, k / 2 * HALF, 0) * look) * d
						fxAll({ t = "zone", pos = Vector3.new(g.X, O.Y + 0.3, g.Z), r = 3 + d * 0.12, color = BONEC, hold = 2, dur = 0.2 })
					end
				end
				task.delay(2, function()
					if rec.dead then
						return
					end
					rec.attacking = false
					for d = 10, RANGE, 10 do
						for k = -2, 2 do
							local g = c + (CFrame.Angles(0, k / 2 * HALF, 0) * look) * d
							fxAll({ t = "burst", pos = Vector3.new(g.X, O.Y + 2, g.Z), r = 3 + d * 0.1, color = BONEC, dur = 0.6 })
						end
					end
					for _, p in Players:GetPlayers() do
						local pr = rootOf(p)
						if pr then
							local to = Vector3.new(pr.Position.X - c.X, 0, pr.Position.Z - c.Z)
							if to.Magnitude <= RANGE and to.Magnitude > 0.1 and math.acos(math.clamp(to.Unit:Dot(look), -1, 1)) <= HALF then
								CombatService.damagePlayer(p, rec.def.atk * 2.2, c, { source = rec, magic = true, element = "dark", knock = 8 })
								if MonsterService.statusPlayer then
									MonsterService.statusPlayer(p, { slow = { mult = 0.6, dur = 3 } })
								end
							end
						end
					end
				end)
			end
		end
	end
	for _, pt in parts do
		if not pt.rec.dead then
			MonsterService.remove(pt.rec)
		end
	end
end

-- 태고룡(설계): 대지 붕괴·태고의 회오리(def) + 태고의 숨결(부채꼴), 2페이즈엔 운석을 부른다
local dropMeteor -- 아래
startPrimordial = function(land, rec, gen)
	local GOLD = Color3.fromRGB(230, 190, 110)
	local phase, nextBreath, nextMeteor = 1, os.clock() + 9, math.huge
	while not rec.dead and generation == gen do
		task.wait(0.25)
		local now = os.clock()
		local who = playersIn(nil)
		local near = {}
		for _, p in who do
			local pr = rootOf(p)
			if pr and flat(pr.Position, rec.root.Position) <= 160 then
				table.insert(near, p)
			end
		end
		if #near == 0 then
			continue
		end
		if phase == 1 and rec.hp / rec.def.hp <= 0.5 then
			phase = 2
			nextMeteor = now + 2
			for _, p in near do
				Remotes.CombatEvent:FireClient(p, { t = "note", text = "태고룡 · 별이 떨어진다" })
			end
		end
		if phase == 2 and now >= nextMeteor then
			nextMeteor = now + 18
			local tr = rootOf(near[math.random(#near)])
			if tr then
				dropMeteor(land, tr.Position, 22, false)
			end
		end
		if now >= nextBreath and not rec.attacking then
			nextBreath = now + 15
			local tr = rootOf(near[math.random(#near)])
			if tr then
				rec.attacking = true
				rec.hum:MoveTo(rec.root.Position)
				local c = rec.root.Position
				local look = Vector3.new(tr.Position.X - c.X, 0, tr.Position.Z - c.Z)
				look = if look.Magnitude > 0.1 then look.Unit else Vector3.new(0, 0, -1)
				rec.root.CFrame = CFrame.lookAt(c, c + look)
				for _, p in near do
					Remotes.CombatEvent:FireClient(p, { t = "note", text = "태고의 숨결" })
				end
				local RANGE, HALF = 70, math.rad(36)
				for d = 12, RANGE, 12 do
					for k = -2, 2 do
						local g = c + (CFrame.Angles(0, k / 2 * HALF, 0) * look) * d
						fxAll({ t = "zone", pos = Vector3.new(g.X, O.Y + 0.3, g.Z), r = 3 + d * 0.12, color = GOLD, hold = 2.2, dur = 0.2 })
					end
				end
				task.delay(2.2, function()
					if rec.dead then
						return
					end
					rec.attacking = false
					for _, p in Players:GetPlayers() do
						local pr = rootOf(p)
						if pr then
							local to = Vector3.new(pr.Position.X - c.X, 0, pr.Position.Z - c.Z)
							if to.Magnitude <= RANGE and to.Magnitude > 0.1 and math.acos(math.clamp(to.Unit:Dot(look), -1, 1)) <= HALF then
								CombatService.damagePlayer(p, rec.def.atk * 2.6, c, { source = rec, magic = true, element = "earth", knock = 12 })
							end
						end
					end
					for d = 10, RANGE, 10 do
						local g = c + look * d
						fxAll({ t = "burst", pos = Vector3.new(g.X, O.Y + 2, g.Z), r = 4 + d * 0.12, color = GOLD, dur = 0.6 })
					end
				end)
			end
		end
	end
end

---------------------------------------------------------------- [운석](원작 필드 효과)
local gigas: { any } = {}
dropMeteor = function(land, at: Vector3, radius: number?, spawnGiga: boolean)
	local M = Floor9.METEOR
	local R = radius or M.r
	local g = Vector3.new(at.X, O.Y, at.Z)
	-- 무대 조명이 켜진 듯 위에서 쏟아지는 붉은 빛(원작)
	local beam = part(land.folder, { Name = "MeteorLight", Shape = Enum.PartType.Cylinder, Size = Vector3.new(220, R * 2, R * 2), CFrame = CFrame.new(g + Vector3.new(0, 110, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(255, 40, 30), Material = Enum.Material.ForceField, Transparency = 0.6, CanCollide = false, CanQuery = false })
	fxAll({ t = "zone", pos = g + Vector3.new(0, 0.3, 0), r = R, color = Color3.fromRGB(255, 50, 40), hold = M.warn, dur = 0.2 })
	fxAll({ t = "zone", pos = g + Vector3.new(0, 0.4, 0), r = M.core, color = Color3.fromRGB(120, 0, 0), hold = M.warn, dur = 0.2 })
	for _, p in Players:GetPlayers() do
		local pr = rootOf(p)
		if pr and flat(pr.Position, g) <= R + 60 then
			Remotes.CombatEvent:FireClient(p, { t = "note", text = "운석" })
		end
	end
	task.delay(M.warn, function()
		beam:Destroy()
		fxAll({ t = "beam", a = g + Vector3.new(0, 200, 0), b = g, w = 6, h = 6, color = Color3.fromRGB(255, 120, 60), hold = 0.1, dur = 0.4 })
		fxAll({ t = "burst", pos = g + Vector3.new(0, 4, 0), r = R, color = Color3.fromRGB(255, 90, 40), dur = 1 })
		for _, p in Players:GetPlayers() do
			local pr = rootOf(p)
			local hum = humOf(p)
			if pr and hum and hum.Health > 0 then
				local d = flat(pr.Position, g)
				if d <= R and math.abs(pr.Position.Y - g.Y) < 40 then
					Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.8, dur = 1.2 })
					if not p:GetAttribute("DevGod") then
						-- 중심부 5m 즉사, 바깥 고정 피해(원작) — 방어·내성과 상관없이
						CombatService.loseHp(p, hum, if d <= M.core then hum.MaxHealth * 10 else M.fixed)
					end
				elseif pr and d <= R + 80 then
					Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.3, dur = 0.8 })
				end
			end
		end
		local crater = part(land.folder, { Name = "Crater", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, R * 0.6, R * 0.6), CFrame = CFrame.new(g + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(40, 20, 16), Material = Enum.Material.CrackedLava, CanCollide = false })
		task.delay(60, function()
			crater:Destroy()
		end)
		if not spawnGiga then
			return
		end
		-- 크레이터 한가운데 벼락 → 기가제르오스(원작)
		task.wait(M.boltDelay)
		local alive = 0
		for i = #gigas, 1, -1 do
			if gigas[i].dead then
				table.remove(gigas, i)
			else
				alive += 1
			end
		end
		fxAll({ t = "beam", a = g + Vector3.new(0, 200, 0), b = g, w = 2, h = 2, color = Color3.fromRGB(190, 230, 255), hold = 0.2, dur = 0.3 })
		if alive < M.maxGiga then
			local rec = MonsterService.spawn("GigaZeros", g + Vector3.new(0, 2, 0), false)
			if rec then
				table.insert(gigas, rec)
				for _, p in Players:GetPlayers() do
					local pr = rootOf(p)
					if pr and flat(pr.Position, g) <= 150 then
						Remotes.CombatEvent:FireClient(p, { t = "note", text = "기가제르오스" })
					end
				end
			end
		end
	end)
end
Floor9Service.dropMeteor = function(at: Vector3)
	local land = Floor9Service.land
	if land then
		dropMeteor(land, at, nil, true)
	end
end

local function meteorLoop(land, gen: number)
	local M = Floor9.METEOR
	while generation == gen do
		task.wait(M.every + math.random() * M.jitter)
		local who = playersIn(nil)
		if #who > 0 then
			local tr = rootOf(who[math.random(#who)])
			if tr then
				local a = math.random() * math.pi * 2
				local off = Vector3.new(math.cos(a), 0, math.sin(a)) * math.random(0, 25)
				dropMeteor(land, tr.Position + off, nil, true)
			end
		end
	end
end

---------------------------------------------------------------- 태고의 제단(설계): 기가제르오스를 셋 잡으면 깨어나 태고룡을 부를 수 있다
local altarCharge = 0
local function refreshAltar(land)
	for k, sk in land.sockets do
		local lit = k <= altarCharge
		sk.Color = if lit then Color3.fromRGB(190, 230, 255) else Color3.fromRGB(50, 50, 60)
		sk.Material = if lit then Enum.Material.Neon else Enum.Material.Glass
	end
	local boss = bosses.PRIMORDIAL
	land.altarPrompt.Enabled = altarCharge >= Floor9.SUMMON_KILLS and not (boss and not boss.dead)
end

table.insert(MonsterService.killListeners, function(rec)
	local land = Floor9Service.land
	if not land then
		return
	end
	if rec.id == "GigaZeros" and Floor9.contains(rec.root.Position) and altarCharge < Floor9.SUMMON_KILLS then
		altarCharge += 1
		refreshAltar(land)
		for _, p in playersIn(nil) do
			Remotes.CombatEvent:FireClient(p, { t = "note", text = string.format("태고의 제단 %d/%d", altarCharge, Floor9.SUMMON_KILLS) })
		end
	elseif rec.floor9 then -- 특수 보스: 한참 뒤 다시(설계)
		local key = rec.floor9
		local gen = generation
		task.delay(600, function()
			if generation == gen and key ~= "PRIMORDIAL" then
				if key == "DRIZEN" then
					spawnBoss(land, key, "Drizen", land.pond, gen)
				elseif key == "BONE" then
					spawnBoss(land, key, "BoneDragon", land.boneArena, gen)
				end
			end
		end)
		if key == "PRIMORDIAL" then
			refreshAltar(land)
		end
	end
end)

---------------------------------------------------------------- 9층 균열(지옥성)
local rift = nil
local function openRift(typeId: string?)
	rift = RiftService.open(9, typeId)
	local land = Floor9Service.land
	if land then
		land.riftPrompt.ObjectText = "균열 · " .. rift.def.name
		land.riftPrompt.Enabled = true
		land.crack.Color = rift.def.accent
	end
	-- 균열이 열리면 지진이라도 난 듯 땅이 흔들린다(원작)
	for _, p in playersIn(nil) do
		Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.5, dur = 2.5 })
		Remotes.CombatEvent:FireClient(p, { t = "note", text = "균열이 열렸다" })
	end
	return rift
end
Floor9Service.openRift = openRift

function Floor9Service.enterRift(player: Player): boolean
	if not rift or not rift.alive or rift.cleared then
		notify(player, "균열이 아직 열리지 않았다", "warn")
		return false
	end
	return RiftService.enter(player, rift)
end

local function toTenth(p: Player)
	if Floor9Service.onTenth and Floor9Service.onTenth(p) then
		return
	end
	DungeonRun.finish(p, "leave")
	local ch = p.Character
	if ch then
		ch:PivotTo(plazaCFrame())
	end
	notify(p, "10층 「심연」 준비 중")
end

---------------------------------------------------------------- 만들기·들어오기
function Floor9Service.generate()
	generation += 1
	local gen = generation
	local rng = Random.new()
	local land = build(rng)
	Floor9Service.land = land
	altarCharge = 0
	refreshAltar(land)
	land.altarPrompt.Triggered:Connect(function(p)
		if altarCharge < Floor9.SUMMON_KILLS or (bosses.PRIMORDIAL and not bosses.PRIMORDIAL.dead) then
			return
		end
		altarCharge = 0
		spawnBoss(land, "PRIMORDIAL", "PrimordialDragon", O + Floor9.ALTAR_AT + Vector3.new(0, 2, -40), gen)
		refreshAltar(land)
		for _, q in playersIn(nil) do
			Remotes.CombatEvent:FireClient(q, { t = "shake", power = 0.7, dur = 3 })
			Remotes.CombatEvent:FireClient(q, { t = "note", text = "태고룡" })
		end
	end)
	land.tenthPrompt.Triggered:Connect(toTenth)
	land.riftPrompt.Triggered:Connect(function(p)
		Floor9Service.enterRift(p)
	end)
	populate(land, gen)
	task.spawn(meteorLoop, land, gen)
	print("[Floor9] 생성 완료")
	return land
end

function Floor9Service.enter(player: Player): boolean
	local land = Floor9Service.land
	if not land or not player.Character then
		return false
	end
	if state[player] then
		state[player].field = nil
	end
	teleport(player, land.start)
	if not DungeonRun.inRun(player) then
		DungeonRun.start(player)
	end
	DungeonRun.setFloor(player, 9, nil)
	return true
end

-- 디버그: 필드 자리
function Floor9Service.fieldSpot(field: string): CFrame?
	local land = Floor9Service.land
	if not land then
		return nil
	end
	if field == "POND" then
		return CFrame.new(land.pond + Vector3.new(-Floor9.DREAM_POND.r - 12, 4, 0))
	elseif field == "ARENA" then
		return CFrame.new(land.boneArena + Vector3.new(0, 4, -50))
	elseif field == "ALTAR" then
		return CFrame.new(O + Floor9.ALTAR_AT + Vector3.new(0, 6, 12))
	elseif field == "GATE" then
		return land.spiritGate.CFrame * CFrame.new(0, -4, -8)
	end
	local f = Floor9.FIELDS[field]
	return if f then CFrame.new(O + f.c + Vector3.new(0, 5, 0)) else land.start
end
function Floor9Service.respawnBoss(key: string): boolean -- 디버그: 특수 보스 바로 다시
	local land = Floor9Service.land
	local old = bosses[key]
	if not land or (old and not old.dead) then
		return false
	end
	if key == "DRIZEN" then
		spawnBoss(land, key, "Drizen", land.pond, generation)
	elseif key == "BONE" then
		spawnBoss(land, key, "BoneDragon", land.boneArena, generation)
	else
		return false
	end
	return true
end
function Floor9Service.chargeAltar(n: number) -- 디버그
	local land = Floor9Service.land
	if land then
		altarCharge = math.clamp(n, 0, Floor9.SUMMON_KILLS)
		refreshAltar(land)
	end
end

---------------------------------------------------------------- 필드 효과·감시
-- 맹독 용암지(설계): 독 내성 −50
table.insert(CombatService.statOverrides, function(player: Player, s)
	if player:GetAttribute("Floor9Field") == "VENOM" then
		local t = s.totals or {}
		local r = (t.res_poison or 0) + (t.resAll or 0) + Floor9.VENOM_RES
		s.elemRes.poison = if r >= 0 then math.min(0.8, r / (r + 100)) else math.max(-0.5, r / 100)
	end
end)

local FIELD_NOTE = { VENOM = "독 내성 −50", DREAM = "꿈꾸는 연못" }

local function tick(dt: number)
	local land = Floor9Service.land
	if not land then
		return
	end
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local st = state[player]
		if not st then
			st = { field = nil, nextSleep = 0 }
			state[player] = st
		end
		local r = rootOf(player)
		local field = if r then Floor9.fieldAt(r.Position) else nil
		if field ~= st.field then
			st.field = field
			local cur = player:GetAttribute("Floor9Field")
			if field or not (cur and (cur == "PRIME" or string.sub(cur, 1, 2) == "H_")) then -- 히든 필드 값(Floor9Hidden)은 건드리지 않는다
				player:SetAttribute("Floor9Field", field)
			end
			if field and DungeonRun.inRun(player) then
				player:SetAttribute("RunFloorName", Floor9.runName(field))
			end
			local note = FIELD_NOTE[field]
			if note then
				Remotes.CombatEvent:FireClient(player, { t = "note", text = note })
			end
			pcall(CombatService.refreshStats, player, false)
		end
		-- 바닥 아래로 떨어지면 도착 지점으로
		if r and r.Position.Y < O.Y - 60 and math.abs(r.Position.X - O.X) <= Floor9.BOX.hx and math.abs(r.Position.Z - O.Z) <= Floor9.BOX.hz then
			teleport(player, land.start)
			continue
		end
		if not r or not field then
			continue
		end
		-- 맹독 용암 웅덩이: 타고 중독(설계)
		if field == "VENOM" then
			local hum = humOf(player)
			for _, hz in land.hazards do
				if hum and flat(r.Position, hz.pos) <= hz.r and r.Position.Y - hz.pos.Y < 6 then
					CombatService.damagePlayer(player, hum.MaxHealth * 0.04 * dt / 0.5, nil, { trap = true, magic = true, element = "poison" })
					if MonsterService.statusPlayer then
						MonsterService.statusPlayer(player, { poison = { dps = hum.MaxHealth * 0.01, dur = 3 } })
					end
					break
				end
			end
		end
		-- [꿈꾸는 연못](원작): 범위 안에서 주기적으로 잠에 빠진다
		if field == "DREAM" and flat(r.Position, land.pond) <= Floor9.DREAM_POND.r + 6 and now >= st.nextSleep then
			st.nextSleep = now + Floor9.DREAM_POND.sleepEvery
			if MonsterService.statusPlayer then
				MonsterService.statusPlayer(player, { stun = Floor9.DREAM_POND.sleep })
			end
			Remotes.CombatEvent:FireClient(player, { t = "note", text = "잠에 빠졌다" })
		end
	end
end

function Floor9Service.start()
	Floor9Service.generate()
	-- 균열 훅: 8층이 먼저 단 것에 이어 붙인다
	local prevCleared, prevExit = RiftService.onCleared, RiftService.onExit
	RiftService.onCleared = function(inst)
		if prevCleared then
			prevCleared(inst)
		end
		if inst.floor == 9 then
			task.wait(3)
			openRift(nil)
		end
	end
	RiftService.onExit = function(player: Player, choice: string, inst)
		if inst.floor ~= 9 then
			if prevExit then
				prevExit(player, choice, inst)
			end
			return
		end
		if choice == "NEXT" then
			toTenth(player)
		else
			Floor9Service.enter(player)
		end
	end
	openRift(nil)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local ok, err = pcall(tick, 0.5)
			if not ok then
				warn("[Floor9] 오류:", err)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		state[p] = nil
	end)
end

return Floor9Service
