-- 9층 히든 필드 「이터널 홀」·「원시 정령의 땅」 — 원작 근거·설계 구분은 Config/Floor9.luau 머리말. 12-03 형태만
--   옛바위 초원 「정령의 문」 → 이터널 홀(대지·물·화염·바람 네 지대, 지대마다 1등급 원시 정령 + 원소 정령 무리, 원시 정령 목격 업적)
--   → 대지의 원시 정령 [토성체]를 끝까지 받아들이면 「원시 정령의 땅」([지양분], 파편 10개 → 탈출구 + 노다지)
--   나가는 정령의 문은 홀 안 어딘가(5분마다 자리를 옮긴다) → 9층 정령의 문으로
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor9 = require(ReplicatedStorage.Shared.Config.Floor9)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MonsterService = require(script.Parent.MonsterService)
local CombatService = require(script.Parent.CombatService)
local AchievementService = require(script.Parent.AchievementService)
local EssenceService = require(script.Parent.EssenceService)
local DungeonRun = require(script.Parent.DungeonRunService)
local SolidGround = require(script.Parent.SolidGround)
local Floor9Service = require(script.Parent.Floor9Service)
local Gen5 = require(script.Parent.Floor5Generator)

local Hidden = {}
local part = Gen5.part
local H = Floor9.HALL
local P = Floor9.PRIME
local HO = H.ORIGIN
local PO = P.ORIGIN
local hall = nil :: any
local prime = nil :: any
local generation = 0
local state: { [Player]: any } = {}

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

local function fxAll(ev)
	Remotes.CombatEvent:FireAllClients(ev)
end

local function note(p: Player, text: string)
	Remotes.CombatEvent:FireClient(p, { t = "note", text = text })
end

local function playersAt(prefix: string): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		local r = rootOf(p)
		local h = r and Floor9.hiddenAt(r.Position)
		if h and string.sub(h, 1, #prefix) == prefix then
			table.insert(out, p)
		end
	end
	return out
end

local function zoneSpot(rng: Random, id: string, margin: number): Vector3
	local z = H.ZONES[id]
	local half = H.ZONE_HALF - margin
	return HO + z.c + Vector3.new(rng:NextNumber(-half, half), 0, rng:NextNumber(-half, half))
end

---------------------------------------------------------------- 이터널 홀(형태만)
local function buildHall(rng: Random)
	local old = Workspace:FindFirstChild("EternalHall")
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "EternalHall"
	local h = { folder = f, primals = {}, gate = nil }
	for _, id in H.ORDER do
		local z = H.ZONES[id]
		local c = HO + z.c
		part(f, { Name = "Floor_" .. id, Size = Vector3.new(H.HALF, 4, H.HALF), CFrame = CFrame.new(c + Vector3.new(0, -2, 0)), Color = z.color:Lerp(Color3.new(0, 0, 0), 0.55), Material = Enum.Material.Slate })
		if id == "EARTH" then
			for _ = 1, 14 do
				local at = zoneSpot(rng, id, 10)
				part(f, { Name = "Monolith", Size = Vector3.new(rng:NextNumber(4, 8), rng:NextNumber(10, 26), rng:NextNumber(4, 8)), CFrame = CFrame.new(at + Vector3.new(0, 6, 0)) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), rng:NextNumber(0, 3), 0), Color = z.color, Material = Enum.Material.Rock })
			end
		elseif id == "WATER" then
			for _ = 1, 8 do
				local at = zoneSpot(rng, id, 20)
				local r = rng:NextNumber(10, 18)
				part(f, { Name = "Pool", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, r * 2, r * 2), CFrame = CFrame.new(at + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = z.color, Material = Enum.Material.Glass, Transparency = 0.3, CanCollide = false })
			end
		elseif id == "FIRE" then
			for _ = 1, 12 do
				local at = zoneSpot(rng, id, 10)
				local crack = part(f, { Name = "Fissure", Size = Vector3.new(rng:NextNumber(2, 4), 0.3, rng:NextNumber(14, 30)), CFrame = CFrame.new(at + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = Color3.fromRGB(255, 110, 40), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
				if rng:NextNumber() < 0.4 then
					glow(crack, Color3.fromRGB(255, 110, 40), 22, 1)
				end
			end
		elseif id == "WIND" then
			for _ = 1, 14 do
				local at = zoneSpot(rng, id, 10)
				part(f, { Name = "FloatStone", Size = Vector3.new(rng:NextNumber(3, 7), rng:NextNumber(2, 4), rng:NextNumber(3, 7)), CFrame = CFrame.new(at + Vector3.new(0, rng:NextNumber(6, 30), 0)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 3), 0), Color = z.color, Material = Enum.Material.Slate })
			end
		end
	end
	-- 바깥 벽 + 지대 사이 낮은 벽(가운데 십자 길은 뚫림)
	local W = H.HALF
	for _, d in { { Vector3.new(0, 0, -W), Vector3.new(W * 2 + 12, 80, 6) }, { Vector3.new(0, 0, W), Vector3.new(W * 2 + 12, 80, 6) },
		{ Vector3.new(-W, 0, 0), Vector3.new(6, 80, W * 2 + 12) }, { Vector3.new(W, 0, 0), Vector3.new(6, 80, W * 2 + 12) } } do
		part(f, { Name = "Edge", Size = d[2], CFrame = CFrame.new(HO + d[1] + Vector3.new(0, 30, 0)), Color = Color3.fromRGB(60, 60, 70), Material = Enum.Material.Slate, Transparency = 0.4 })
	end
	for _, sgn in { -1, 1 } do
		part(f, { Name = "Divider", Size = Vector3.new(4, 6, W - 30), CFrame = CFrame.new(HO + Vector3.new(0, 3, sgn * (W + 30) / 2)), Color = Color3.fromRGB(90, 90, 100), Material = Enum.Material.Slate })
		part(f, { Name = "Divider", Size = Vector3.new(W - 30, 6, 4), CFrame = CFrame.new(HO + Vector3.new(sgn * (W + 30) / 2, 3, 0)), Color = Color3.fromRGB(90, 90, 100), Material = Enum.Material.Slate })
	end
	-- 나가는 정령의 문(자리는 moveGate가 정한다)
	local gate = part(f, { Name = "ExitGate", Size = Vector3.new(9, 16, 0.6), CFrame = CFrame.new(HO + Vector3.new(0, 8.5, 0)), Color = Color3.fromRGB(120, 230, 210), Material = Enum.Material.Neon, Transparency = 0.4, CanCollide = false })
	glow(gate, Color3.fromRGB(120, 230, 210), 30, 1.6)
	h.gate = gate
	h.gatePrompt = prompt(gate, "나가기", "정령의 문", 0.6)
	f.Parent = Workspace
	return h
end

local function moveGate(rng: Random)
	if not hall then
		return
	end
	local id = H.ORDER[rng:NextInteger(1, #H.ORDER)]
	local at = zoneSpot(rng, id, 20)
	hall.gate.CFrame = CFrame.new(at + Vector3.new(0, 8.5, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	hall.gateZone = id
end

---------------------------------------------------------------- 원시 정령의 땅(형태만)
local function buildPrime(rng: Random)
	local old = Workspace:FindFirstChild("PrimeLand")
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "PrimeLand"
	local pl = { folder = f, broken = 0, qualified = false, shards = {}, emptySince = nil, nextBonanza = 0 }
	part(f, { Name = "Ground", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, P.R * 2 + 20, P.R * 2 + 20), CFrame = CFrame.new(PO + Vector3.new(0, -2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(110, 92, 60), Material = Enum.Material.Ground })
	for k = 1, 24 do
		local a = k / 24 * math.pi * 2
		part(f, { Name = "Edge", Size = Vector3.new(12, 60, 6), CFrame = CFrame.new(PO + Vector3.new(math.cos(a) * (P.R + 10), 26, math.sin(a) * (P.R + 10))) * CFrame.Angles(0, -a + math.pi / 2, 0), Color = Color3.fromRGB(90, 76, 50), Material = Enum.Material.Rock, Transparency = 0.3 })
	end
	SolidGround.ring(f, PO, P.R + 6, PO.Y - 4, PO.Y + 90)
	-- 가운데 큰 나무 뿌리(형태만) — 양분의 땅
	part(f, { Name = "Root", Shape = Enum.PartType.Cylinder, Size = Vector3.new(40, 10, 10), CFrame = CFrame.new(PO + Vector3.new(0, 18, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(90, 70, 46), Material = Enum.Material.Wood })
	pl.start = CFrame.lookAt(PO + Vector3.new(0, 4, P.R - 16), PO + Vector3.new(0, 4, 0))
	f.Parent = Workspace
	return pl
end

local function spawnShards(gen: number)
	if not prime then
		return
	end
	local rng = Random.new()
	for id, n in P.SHARDS do
		for _ = 1, n do
			local a = rng:NextNumber(0, math.pi * 2)
			local d = rng:NextNumber(24, P.R - 10)
			local rec = MonsterService.spawn(id, PO + Vector3.new(math.cos(a) * d, 2, math.sin(a) * d), false)
			if rec then
				rec.primeShard = gen
				table.insert(prime.shards, rec)
			end
		end
	end
	for k = 1, 2 do
		local a = k * math.pi
		local entries = {}
		for j = 1, 3 do
			table.insert(entries, { id = "EarthSpirit", pos = PO + Vector3.new(math.cos(a) * 60 + j * 4, 2, math.sin(a) * 60) })
		end
		MonsterService.spawnMixed(entries, nil, { noNav = true })
	end
end

local function qualify()
	prime.qualified = true
	-- 탈출구 + 노다지(원작: 자격을 얻어 탈출구로 / 1분에 한 번꼴로 히든 피스가 나오는 노다지)
	local exit = part(prime.folder, { Name = "PrimeExit", Size = Vector3.new(9, 16, 0.6), CFrame = CFrame.new(PO + Vector3.new(0, 8.5, -24)), Color = Color3.fromRGB(210, 190, 120), Material = Enum.Material.Neon, Transparency = 0.35, CanCollide = false })
	glow(exit, Color3.fromRGB(230, 210, 140), 26, 1.4)
	local pr = prompt(exit, "나가기", "탈출구", 0.6)
	pr.Triggered:Connect(function(p)
		Hidden.leave(p)
	end)
	local vein = part(prime.folder, { Name = "Bonanza", Size = Vector3.new(8, 5, 8), CFrame = CFrame.new(PO + Vector3.new(0, 2.5, 14)) * CFrame.Angles(0, 0.6, 0), Color = Color3.fromRGB(240, 200, 90), Material = Enum.Material.Neon, Transparency = 0.1 })
	glow(vein, Color3.fromRGB(255, 210, 110), 30, 1.6)
	prime.vein = vein
	prime.nextBonanza = os.clock() + 5
	for _, p in playersAt("PRIME") do
		note(p, "자격을 얻었다")
		Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.4, dur = 1.5 })
	end
end

local function bonanza()
	local pool = P.BONANZA_POOL
	local id = pool[math.random(#pool)]
	local e = Essences.list[id]
	if not e or not prime.vein then
		return
	end
	local at = prime.vein.Position + Vector3.new(math.random(-6, 6), 4, math.random(-6, 6))
	EssenceService.spawnOrb(id, math.random(#e.colors), at)
	fxAll({ t = "burst", pos = at, r = 4, color = Color3.fromRGB(255, 220, 120), dur = 0.6 })
	for _, p in playersAt("PRIME") do
		note(p, "히든 피스")
	end
end

---------------------------------------------------------------- 몬스터
local function spawnPack(id: string, gen: number)
	local rng = Random.new()
	local z = H.ZONES[id]
	local at = zoneSpot(rng, id, 25)
	local entries = {}
	for _ = 1, rng:NextInteger(H.PACK[1], H.PACK[2]) do
		table.insert(entries, { id = z.spirit, pos = at + Vector3.new(rng:NextNumber(-8, 8), 2, rng:NextNumber(-8, 8)) })
	end
	MonsterService.spawnMixed(entries, function()
		task.delay(50, function() -- 12-10: 90 → 50초
			if generation == gen then
				spawnPack(id, gen)
			end
		end)
	end, { noNav = true })
end

local startToseong -- 아래

local function spawnPrimal(id: string, gen: number)
	local z = H.ZONES[id]
	local at = HO + z.c + Vector3.new(0, 2, 0)
	local rec = MonsterService.spawn(z.primal, at, false)
	if not rec then
		return
	end
	rec.home = at
	rec.hallPrimal = id
	hall.primals[id] = rec
	if id == "EARTH" then
		task.spawn(startToseong, rec, gen)
	end
end

-- [토성체](원작 이능 이름): 대지의 원시 정령이 사람 발밑을 굳힌다. 4초 내내 그 안에 서 있으면(온전히 받아들이면) 원시 정령의 땅으로,
-- 중간에 들어오거나 끝에만 걸리면 굳어서(속박) 피해 — 설계
startToseong = function(rec, gen: number)
	local T = P.TOSEONG
	local EARTH = Color3.fromRGB(170, 130, 80)
	local nextCast = os.clock() + 8
	while not rec.dead and generation == gen do
		task.wait(0.25)
		if os.clock() < nextCast or rec.attacking then
			continue
		end
		local near = {}
		for _, p in playersAt("H_EARTH") do
			local pr = rootOf(p)
			if pr and flat(pr.Position, rec.root.Position) <= 70 then
				table.insert(near, p)
			end
		end
		if #near == 0 then
			continue
		end
		nextCast = os.clock() + T.every
		local target = near[math.random(#near)]
		local tr = rootOf(target)
		if not tr then
			continue
		end
		local c = Vector3.new(tr.Position.X, HO.Y, tr.Position.Z)
		fxAll({ t = "zone", pos = c + Vector3.new(0, 0.3, 0), r = T.r, color = EARTH, hold = T.warn, dur = 0.2 })
		for _, p in near do
			note(p, "토성체")
		end
		local inside: { [Player]: number } = {}
		local samples = 0
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < T.warn do
				samples += 1
				for _, p in Players:GetPlayers() do
					local pr = rootOf(p)
					if pr and flat(pr.Position, c) <= T.r and math.abs(pr.Position.Y - c.Y) < 12 then
						inside[p] = (inside[p] or 0) + 1
					end
				end
				task.wait(0.25)
			end
			if rec.dead then
				return
			end
			fxAll({ t = "burst", pos = c + Vector3.new(0, 2, 0), r = T.r, color = EARTH, dur = 0.6 })
			for _, p in Players:GetPlayers() do
				local pr = rootOf(p)
				if not pr or flat(pr.Position, c) > T.r then
					continue
				end
				if (inside[p] or 0) >= samples - 1 then -- 끝까지 받아들였다(원작) → 원시 정령의 땅
					Hidden.toPrime(p)
				else
					CombatService.damagePlayer(p, rec.def.atk * 1.6, c, { source = rec, magic = true, element = "earth" })
					if MonsterService.statusPlayer then
						MonsterService.statusPlayer(p, { root = 2 })
					end
					note(p, "굳었다")
				end
			end
		end)
	end
end

table.insert(MonsterService.killListeners, function(rec)
	if rec.hallPrimal then -- 원시 정령: 한참 뒤 다시(설계)
		local id, gen = rec.hallPrimal, generation
		task.delay(600, function()
			if generation == gen and hall then
				spawnPrimal(id, gen)
			end
		end)
	elseif rec.primeShard and prime and rec.primeShard == prime.gen and not prime.qualified then
		prime.broken += 1
		for _, p in playersAt("PRIME") do
			note(p, string.format("파편 %d/%d", prime.broken, P.NEED))
		end
		if prime.broken >= P.NEED then
			qualify()
		end
	end
end)

---------------------------------------------------------------- 들어오기·나가기
local function teleport(player: Player, cf: CFrame)
	Floor9Service.teleport(player, cf)
end

function Hidden.toHall(player: Player, zoneId: string?)
	if not hall or not player.Character then
		return false
	end
	local rng = Random.new()
	local id = zoneId or H.ORDER[rng:NextInteger(1, #H.ORDER)] -- 들어가면 네 지대 가운데 아무 데나(설계)
	local at = zoneSpot(rng, id, 30)
	teleport(player, CFrame.lookAt(at + Vector3.new(0, 4, 0), HO + H.ZONES[id].c + Vector3.new(0, 4, 0)))
	note(player, "이터널 홀")
	if not DungeonRun.inRun(player) then
		DungeonRun.start(player)
	end
	DungeonRun.setFloor(player, 9, nil)
	return true
end

function Hidden.toPrime(player: Player)
	if not prime or not player.Character then
		return false
	end
	teleport(player, prime.start)
	note(player, "원시 정령의 땅")
	Remotes.CombatEvent:FireClient(player, { t = "shake", power = 0.5, dur = 2 })
	pcall(AchievementService.unlock, player, "primeLand")
	return true
end

function Hidden.leave(player: Player)
	local cf = Floor9Service.fieldSpot("GATE")
	if cf then
		teleport(player, cf)
	else
		Floor9Service.enter(player)
	end
end

-- 디버그
function Hidden.gateCFrame(): CFrame?
	return hall and hall.gate.CFrame * CFrame.new(0, -4, -8)
end

---------------------------------------------------------------- 지대 효과·감시
table.insert(CombatService.statOverrides, function(player: Player, s)
	local f = player:GetAttribute("Floor9Field")
	local el = if f == "H_EARTH" then "earth" elseif f == "H_FIRE" then "fire" else nil
	if el then
		local t = s.totals or {}
		local r = (t["res_" .. el] or 0) + (t.resAll or 0) + H.RES
		s.elemRes[el] = if r >= 0 then math.min(0.8, r / (r + 100)) else math.max(-0.5, r / 100)
	end
end)

local FIELD_NOTE = { H_FIRE = "화염 지대 · 열기", H_WATER = "물 지대", H_WIND = "바람 지대", H_EARTH = "대지 지대", PRIME = "지양분" }

local function tick(dt: number)
	if not hall then
		return
	end
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local st = state[player]
		if not st then
			st = { field = nil, nextGust = 0 }
			state[player] = st
		end
		local r = rootOf(player)
		local field = if r then Floor9.hiddenAt(r.Position) else nil
		if field ~= st.field then
			local was = st.field
			st.field = field
			if field then
				player:SetAttribute("Floor9Field", field)
				if DungeonRun.inRun(player) then
					player:SetAttribute("RunFloorName", Floor9.runName(field))
				end
				local n = FIELD_NOTE[field]
				if n then
					note(player, n)
				end
			elseif was then
				local cur = player:GetAttribute("Floor9Field")
				if cur and (cur == "PRIME" or string.sub(cur, 1, 2) == "H_") then
					player:SetAttribute("Floor9Field", nil)
				end
			end
			pcall(CombatService.refreshStats, player, false)
		end
		if not r or not field then
			continue
		end
		local hum = humOf(player)
		if not hum or hum.Health <= 0 then
			continue
		end
		-- 바닥 아래로 떨어지면
		if r.Position.Y < HO.Y - 50 then
			if field == "PRIME" then
				teleport(player, prime.start)
			else
				Hidden.toHall(player, st.lastZone)
			end
			continue
		end
		if string.sub(field, 1, 2) == "H_" then
			st.lastZone = string.sub(field, 3)
		end
		if field == "H_FIRE" then -- 화염 지대 열기(설계)
			CombatService.damagePlayer(player, hum.MaxHealth * H.HEAT * dt, nil, { trap = true, magic = true, element = "fire" })
		elseif field == "H_WATER" and MonsterService.statusPlayer then -- 물 지대: 둔화(설계)
			MonsterService.statusPlayer(player, { slow = { mult = H.WATER_SLOW, dur = 0.8 } })
		elseif field == "H_WIND" and now >= st.nextGust then -- 바람 지대 돌풍(설계)
			st.nextGust = now + H.GUST.every + math.random() * 3
			local a = math.random() * math.pi * 2
			local from = r.Position + Vector3.new(math.cos(a) * 6, 0, math.sin(a) * 6)
			fxAll({ t = "burst", pos = r.Position, r = 6, color = Color3.fromRGB(200, 240, 220), dur = 0.4 })
			CombatService.damagePlayer(player, hum.MaxHealth * 0.02, from, { trap = true, knock = H.GUST.knock })
			note(player, "돌풍")
		elseif field == "PRIME" then -- [지양분](원작 이름): 체력이 차오르지만 몸이 무겁다(설계)
			hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * P.REGEN * dt)
			if MonsterService.statusPlayer then
				MonsterService.statusPlayer(player, { slow = { mult = P.SLOW, dur = 0.8 } })
			end
		end
		-- 원시 정령 목격(원작: 1등급 원시 정령을 마주치기만 해도 신화적인 발견, 12-10 합침)
		if not st.sighted then
			for _, rec in hall.primals do
				if not rec.dead and (rec.root.Position - r.Position).Magnitude <= H.SIGHT then
					st.sighted = true
					pcall(AchievementService.myth, player, "primal")
					break
				end
			end
		end
	end
	-- 원시 정령의 땅: 노다지 / 비면 처음으로
	if prime then
		local inside = playersAt("PRIME")
		if prime.qualified and #inside > 0 and now >= prime.nextBonanza then
			prime.nextBonanza = now + P.BONANZA
			bonanza()
		end
		if #inside == 0 and (prime.qualified or prime.broken > 0) then
			prime.emptySince = prime.emptySince or now
			if now - prime.emptySince > 60 then
				Hidden.resetPrime()
			end
		else
			prime.emptySince = nil
		end
	end
	-- 나가는 정령의 문은 가끔 자리를 옮긴다(설계)
	if now >= (hall.nextGateMove or 0) then
		hall.nextGateMove = now + H.GATE_MOVE
		moveGate(Random.new())
	end
end

function Hidden.resetPrime()
	if prime then
		for _, rec in prime.shards do
			if not rec.dead then
				MonsterService.remove(rec)
			end
		end
	end
	prime = buildPrime(Random.new())
	prime.gen = (generation * 1000) + math.random(1, 999)
	spawnShards(prime.gen)
end

function Hidden.start()
	generation += 1
	local gen = generation
	local rng = Random.new()
	hall = buildHall(rng)
	hall.gatePrompt.Triggered:Connect(function(p)
		Hidden.leave(p)
	end)
	moveGate(rng)
	hall.nextGateMove = os.clock() + H.GATE_MOVE
	for _, id in H.ORDER do
		spawnPrimal(id, gen)
		for _ = 1, H.PACKS do
			spawnPack(id, gen)
		end
	end
	Hidden.resetPrime()
	-- 옛바위 초원 「정령의 문」 → 이터널 홀
	local land = Floor9Service.land
	if land and land.spiritGate then
		local pr = prompt(land.spiritGate, "들어가기", "정령의 문", 0.8)
		pr.Triggered:Connect(function(p)
			Hidden.toHall(p, nil)
		end)
	end
	task.spawn(function()
		while true do
			task.wait(0.25)
			local ok, err = pcall(tick, 0.25)
			if not ok then
				warn("[Floor9Hidden] 오류:", err)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		state[p] = nil
	end)
	print("[Floor9Hidden] 이터널 홀·원시 정령의 땅 생성 완료")
end

return Hidden
