-- 6층 대해 (원작 근거·설계 구분은 Config/Floor6.luau 머리말) — 12-03 형태만(지형·효과·부품은 나중에 다시)
--   5층 6층 포탈 → 시작의 섬 라이미아(백색 모래사장, 에메랄드빛 바다, 진짜 하늘)
--   부두에서 출항 → 섬 고르기(배를 타고 바다를 건너는 짧은 항해). 7층 항로는 무풍지대: 마석 추진(빨리) 또는 노 젓기(느리게)
--   파루네 섬: 크룽비 등 배회 무리 + 파도의 비석으로 웨이브 시작(바닷길이 파도로 막힘, 세 웨이브, 웨이브마다 4등급 중간보스)
--     → 세 웨이브를 다 막으면 1분 동안 「폭풍에 맞서기」: 네 번째 웨이브 + 3등급 스톰거쉬(레이드, 12-03 저녁)
--   항로의 끝: 7층 포탈(암흑대륙) / 그랜드록 동쪽 빙해 → 7층 아이스록(원작: 그랜드록을 넘어 닿는다)
-- 플레이어 속성(클라이언트가 씀): Floor6Island(RAIMIA·PARUNE·GATE·SEA)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor6 = require(ReplicatedStorage.Shared.Config.Floor6)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MonsterService = require(script.Parent.MonsterService)
local SpawnPool = require(script.Parent.SpawnPool)
local CombatService = require(script.Parent.CombatService)
local PlayerData = require(script.Parent.PlayerData)
local DungeonRun = require(script.Parent.DungeonRunService)
local SolidGround = require(script.Parent.SolidGround)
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
				local total = Manastones.sum(d.manastones)
				if total >= Floor6.CALM_STONES then
					local left = Floor6.CALM_STONES
					for _, g in Manastones.GRADES do -- 9등급부터
						local n = math.min(left, Manastones.count(d, g))
						if n > 0 then
							Manastones.add(d, g, -n)
							left -= n
						end
					end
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
		secs /= 1.5 -- [순풍](원작: 타고 있는 배 +50%) — 12-03 저녁: 벨라리오스 정수가 아니어서 지금 주는 곳 없음(나중에 순풍을 가진 정수가 생기면 Tailwind 속성으로)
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

local function spawnPack(land, spot: Vector3, gen: number, pool, index: number)
	local comp = Floor6.PACKS[land.rng:NextInteger(1, #Floor6.PACKS)]
	local entries = {}
	for _, id in rollPack(land.rng, comp) do
		local a = land.rng:NextNumber(0, math.pi * 2)
		table.insert(entries, { id = id, pos = groundAt(spot + Vector3.new(math.cos(a), 0, math.sin(a)) * land.rng:NextNumber(1, 7)) })
	end
	MonsterService.spawnMixed(entries, function()
		task.delay(Floor6.RESPAWN, function()
			if generation == gen then
				local s2, i2 = pool:move(index) -- 12-23 비어 있는 다른 자리에서
				spawnPack(land, s2, gen, pool, i2)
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
	local cleared = #nearPlayers() > 0 and generation == gen
	if cleared then
		say("파도가 잦아들었다")
	end
	waveLock = false
	setWaveWall(land, false)
	land.waveReadyAt = os.clock() + Floor6.WAVE_COOLDOWN
	if cleared and land.stormPrompt then -- 세 웨이브를 다 막았다 → 잠깐 동안 네 번째 웨이브(폭풍)를 열 수 있다(설계)
		land.stormUntil = os.clock() + Floor6.STORM_WAVE.window
		land.stormPrompt.Enabled = true
		land.wavePrompt.Enabled = false -- 같은 비석에 손잡이가 둘이면 하나만 뜬다 → 그동안 웨이브 손잡이는 숨김
		task.delay(Floor6.STORM_WAVE.window, function()
			if land.stormPrompt and os.clock() >= (land.stormUntil or 0) then
				land.stormPrompt.Enabled = false
				land.wavePrompt.Enabled = true
			end
		end)
	end
end

---------------------------------------------------------------- 네 번째 웨이브: 3등급 스톰거쉬(원작: 10~14인 모드의 최종 보스)
local function setHp(rec, hp: number)
	rec.hp = math.clamp(hp, 1, rec.def.hp)
	rec.hum.Health = rec.hp
	rec.fill.Size = UDim2.fromScale(math.clamp(rec.hp / rec.def.hp, 0, 1), 1)
	rec.model:SetAttribute("Hp", rec.hp)
end

local STORMC, RAINC = Color3.fromRGB(150, 210, 220), Color3.fromRGB(70, 120, 200)
-- 스킬 이름·효과는 원작, 주기·수치는 설계
local function startStormgush(rec, gen: number)
	local now0 = os.clock()
	local nextRoar, nextKin = now0 + 10, now0 + 18
	local rainDone, callDone, priestDone = false, false, false
	local rainUntil, kinUntil = 0, 0
	local baseRegen, baseAtk = rec.def.regen, rec.def.atk
	local function near(r: number): { Player }
		local out = {}
		for _, p in Players:GetPlayers() do
			local pr = rootOf(p)
			if pr and flat(pr.Position, rec.root.Position) <= r and math.abs(pr.Position.Y - rec.root.Position.Y) < 30 then
				table.insert(out, p)
			end
		end
		return out
	end
	local function note(text: string)
		for _, p in near(90) do
			Remotes.CombatEvent:FireClient(p, { t = "note", text = text })
		end
	end
	while not rec.dead and generation == gen do
		task.wait(0.25)
		local now = os.clock()
		local frac = rec.hp / rec.def.hp
		-- 비가 오는 동안·혈족 동안: 재생력·육체 수치 상승
		local regenMult = (if now < rainUntil then 2 else 1) * (if now < kinUntil then 3 else 1)
		rec.def.regen = baseRegen * regenMult
		rec.def.atk = baseAtk * (if now < rainUntil then 1.15 else 1) * (if now < kinUntil then 1.2 else 1)
		if not rainDone and frac <= 0.7 then -- [기우제]: 비가 내려 재생력·육체가 크게 오르고, 적은 각종 디버프(원작)
			rainDone = true
			rainUntil = now + 30
			note("기우제")
			Remotes.CombatEvent:FireAllClients({ t = "zone", pos = rec.root.Position - Vector3.new(0, 2, 0), r = 46, color = RAINC, hold = 30, dur = 0.5 })
		end
		if not callDone and frac <= 0.4 then -- [폭풍부름]: 바람을 빨아들여 회복 — 비가 오면 연계로 체력까지 크게(원작)
			callDone = true
			note("폭풍부름")
			setHp(rec, rec.hp + rec.def.hp * (if now < rainUntil then 0.15 else 0.05))
			for _, p in near(30) do
				local pr = rootOf(p)
				if pr then
					local to = rec.root.Position - pr.Position
					Remotes.CombatEvent:FireClient(p, { t = "dash", dir = Vector3.new(to.X, 0, to.Z).Unit, dist = math.min(8, to.Magnitude - 6), dur = 0.4 })
				end
			end
		end
		if not priestDone and frac <= 0.1 then -- [폭풍의 제사장]: 게이지가 찰 때까지 못 움직이는 대신 모든 피해 면역 → 방어 대폭·주변 광역, 스킬 못 씀(원작)
			priestDone = true
			note("폭풍의 제사장")
			rec.immune = true
			local d = rec.def
			local sp = d.speed
			d.speed = 0
			rec.hum.WalkSpeed = 0
			Remotes.CombatEvent:FireAllClients({ t = "zone", pos = rec.root.Position - Vector3.new(0, 2, 0), r = 14, color = STORMC, hold = 6, dur = 0.3 })
			task.delay(6, function()
				if rec.dead then
					return
				end
				rec.immune = nil
				d.speed = sp
				d.def *= 3
				d.physRes = 0.6
				d.pillars = nil
				d.stormEye = nil
				d.slam = nil
				task.spawn(function()
					while not rec.dead and generation == gen do
						Remotes.CombatEvent:FireAllClients({ t = "burst", pos = rec.root.Position, r = 12, color = STORMC, dur = 0.4 })
						for _, p in near(12) do
							CombatService.damagePlayer(p, rec.def.atk * 0.6, rec.root.Position, { source = rec, magic = true, element = "lightning" })
						end
						task.wait(1)
					end
				end)
			end)
		end
		local who = near(70)
		if #who == 0 or rec.immune or priestDone then
			continue
		end
		if now < rainUntil and math.random() < 0.06 then -- 비를 맞은 적: 각종 디버프(설계: 둔화·영혼력 빼앗김)
			for _, p in near(46) do
				MonsterService.statusPlayer(p, { slow = { mult = 0.8, dur = 2 }, drain = 0.02 })
			end
		end
		if now >= nextRoar and not rec.attacking then -- [폭군의 포효]: 반경 10m 최대 2초 기절, 항마력·정신에 비례해 줄어든다(원작)
			nextRoar = now + 16
			rec.attacking = true
			rec.hum:MoveTo(rec.root.Position)
			note("폭군의 포효")
			Remotes.CombatEvent:FireAllClients({ t = "zone", pos = rec.root.Position - Vector3.new(0, 2, 0), r = 18, color = Color3.fromRGB(230, 220, 200), hold = 1, dur = 0.2 })
			task.delay(1, function()
				rec.attacking = false
				if rec.dead then
					return
				end
				Remotes.CombatEvent:FireAllClients({ t = "burst", pos = rec.root.Position, r = 18, color = Color3.fromRGB(230, 220, 200), dur = 0.5 })
				for _, p in near(18) do
					MonsterService.statusPlayer(p, { stun = 2 })
				end
			end)
		end
		if now >= nextKin then -- [폭풍의 혈족]: 일시적으로 재생력·육체 급증(원작)
			nextKin = now + 28
			kinUntil = now + 8
			note("폭풍의 혈족")
			Remotes.CombatEvent:FireAllClients({ t = "burst", pos = rec.root.Position, r = 8, color = Color3.fromRGB(90, 200, 160), dur = 0.6 })
		end
	end
end

local function runStorm(land, gen: number, starter: Player)
	waveLock = true
	setWaveWall(land, true)
	local c = islandCenter("PARUNE")
	local r = Floor6.ISLANDS.PARUNE.r
	local W = Floor6.STORM_WAVE
	local state = { alive = 0 }
	local function nearCount(): number
		local n = 0
		for _, p in Players:GetPlayers() do
			local rr = rootOf(p)
			if rr and flat(rr.Position, c) <= r + 30 then
				n += 1
				Remotes.CombatEvent:FireClient(p, { t = "note", text = "폭풍의 웨이브" })
				Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.4, dur = 1.5 })
			end
		end
		return n
	end
	nearCount()
	local function spawnAt(id: string)
		local a = math.random() * math.pi * 2
		local at = groundAt(c + Vector3.new(math.cos(a), 0, math.sin(a)) * (r - 12))
		local rec = MonsterService.spawn(id, at, false)
		if rec then
			rec.nav = false
			rec.wave = state
			rec.target = starter.Parent and starter or nil
			state.alive += 1
		end
		return rec
	end
	for id, n in W.mobs do
		for _ = 1, n do
			spawnAt(id)
		end
	end
	local boss = spawnAt(W.boss)
	if boss then
		boss.home = boss.root.Position
		task.spawn(startStormgush, boss, gen)
	end
	while generation == gen do
		task.wait(1)
		local n = 0
		for _, p in Players:GetPlayers() do
			local rr = rootOf(p)
			if rr and flat(rr.Position, c) <= r + 30 then
				n += 1
			end
		end
		if state.alive <= 0 or n == 0 then
			break
		end
	end
	if boss and not boss.dead then -- 섬에 아무도 없으면 폭풍도 물러간다
		MonsterService.remove(boss)
	end
	waveLock = false
	setWaveWall(land, false)
	land.waveReadyAt = os.clock() + Floor6.WAVE_COOLDOWN
end
Floor6Service.runStorm = function(starter: Player) -- 디버그
	local land = Floor6Service.land
	if land and not waveLock then
		task.spawn(runStorm, land, generation, starter)
		return true
	end
	return false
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
	-- 바다(형태만). 섬 둘레는 허리 깊이의 얕은 바닥 + 더 못 나가게 막는 벽(12-24: 바닥이 없어 빠졌다가 끌어올려지던 것)
	for _, t in SolidGround.tiles(CFrame.new(O + Vector3.new(0, Floor6.SEA_Y - 0.5, 0)), Vector3.new(Floor6.SEA_HALF * 2, 1, Floor6.SEA_HALF * 2)) do
		part(folder, { Name = "Sea", Size = t[2], CFrame = t[1], Color = SEA, Material = Enum.Material.Glass, Transparency = 0.15, CanCollide = false, CanQuery = false })
	end
	local land = { folder = folder, rng = rng, docks = {}, waveWall = {}, waveReadyAt = 0 }
	for id in Floor6.ISLANDS do
		buildIsland(folder, id, rng)
		land.docks[id] = buildDock(folder, id)
		local c, r = islandCenter(id), Floor6.ISLANDS[id].r
		SolidGround.bed(folder, c, r + 74, O.Y + Floor6.SEA_Y - 3)
		SolidGround.ring(folder, c, r + 70, O.Y - 12, O.Y + 120)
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
	local sp = prompt(waveStone, "폭풍에 맞서기", "네 번째 웨이브", 1)
	sp.Enabled = false
	land.stormPrompt = sp
	land.wavePrompt = wp
	sp.Triggered:Connect(function(p)
		if waveLock or os.clock() >= (land.stormUntil or 0) then
			return
		end
		land.stormUntil = 0
		sp.Enabled = false
		wp.Enabled = true
		task.spawn(runStorm, land, gen, p)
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
	local packSpots = {}
	for _ = 1, Floor6.PACK_SPOTS + 2 do -- +2 = 옮겨 다닐 빈자리
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(30, pr6 * 0.7)
		table.insert(packSpots, pc + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d))
	end
	local pool = SpawnPool.new(packSpots)
	pool:fill(function(spot, i)
		spawnPack(land, spot, gen, pool, i)
	end)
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
	if Floor6Service.doom then
		Floor6Service.doom.build(land, s)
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
local STAT_FIELDS = { ATLANTE = true, ARTA_BASE = true }
local function tick()
	local land = Floor6Service.land
	if not land then
		return
	end
	for _, player in Players:GetPlayers() do
		local r = rootOf(player)
		local where = r and (Floor6.islandAt(r.Position) or Floor6.deepAt(r.Position))
		local was = player:GetAttribute("Floor6Island")
		if was ~= where then
			player:SetAttribute("Floor6Island", where)
			if where and DungeonRun.inRun(player) then
				player:SetAttribute("RunFloorName", Floor6.NAME .. " · " .. Floor6.name(where))
			end
			if STAT_FIELDS[where :: any] or STAT_FIELDS[was] then -- 필드 효과가 전투 수치를 바꾸는 곳([과호흡]·[영혼 봉인])
				pcall(CombatService.refreshStats, player, false)
			end
		end
		if where == "ATLANTE" or where == "RUINS" or where == "CATACOMB" or where == "DOOM" or where == "ARTA_BASE" then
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
			if Floor6Service.doom then
				local ok3, err3 = pcall(Floor6Service.doom.tick, os.clock(), 0.5)
				if not ok3 then
					warn("[Floor6Doom] 오류:", err3)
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
