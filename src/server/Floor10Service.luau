-- 10층 심연 (원작 근거·설계 구분은 Config/Floor10.luau 머리말) — 12-03 형태만(지형·효과·부품은 나중에 다시)
--   9층 10층 포탈·균열 다음 → 남쪽 도착 → 서 탐식의 둥지(길티고스) / 동 종말의 늪(스닉투라) / 가운데 타락의 첨탑(크립티드)
--   → 북쪽 함정 타일 다리(원작: 밟기만 해도 즉사) → 군주의 제단(계층군주 녹타르, 설계) → 심연의 문
--   녹타르를 같이 잡은 사람들(AbyssKey 같은 값)만 문을 열고, 문 너머 「심연의 방」은 무리마다 따로(12-03 결정)
--   심연의 방(원작: 정확한 선택지를 정확한 순서대로, 실패하면 최대 파티 전멸): 문장 기둥 여섯 · 다섯 순서
-- 플레이어 속성(클라이언트가 씀): Floor10Field(ABYSS·NEST·SWAMP·SPIRE·DOOR·ROOM), AbyssKey(녹타르 처치 무리)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor10 = require(ReplicatedStorage.Shared.Config.Floor10)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MonsterService = require(script.Parent.MonsterService)
local CombatService = require(script.Parent.CombatService)
local DungeonRun = require(script.Parent.DungeonRunService)
local AchievementService = require(script.Parent.AchievementService)
local Gen5 = require(script.Parent.Floor5Generator)

local Floor10Service = {}
Floor10Service.land = nil :: any
local part = Gen5.part
local O = Floor10.ORIGIN
local generation = 0
local state: { [Player]: any } = {}
local specials: { [any]: any } = {} -- 길티고스·크립티드: 따로 도는 패턴
local bosses: { [string]: any } = {}
local rooms: { [string]: any } = {} -- AbyssKey → 심연의 방
local keySeq = 0

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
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

local function flatDir(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 0.05 then f.Unit else Vector3.new(0, 0, -1)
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

-- 키 큰 부품은 가운데까지 재는 거리 때문에 닿지 않는다 → 밑동 Attachment 에 단다
local function prompt(p: BasePart, action: string, object: string, hold: number, low: number?): ProximityPrompt
	local holder: Instance = p
	if low then
		local a = Instance.new("Attachment")
		a.Position = Vector3.new(0, -p.Size.Y / 2 + low, 0)
		a.Parent = p
		holder = a
	end
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = action
	pr.ObjectText = object
	pr.HoldDuration = hold
	pr.MaxActivationDistance = 12
	pr.RequiresLineOfSight = false
	pr.Parent = holder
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
Floor10Service.teleport = teleport

local function fxAll(ev)
	Remotes.CombatEvent:FireAllClients(ev)
end

local function toP(player: Player, ev)
	Remotes.CombatEvent:FireClient(player, ev)
end

local function playersNear(pos: Vector3, r: number): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		local pr = rootOf(p)
		if pr and flat(pr.Position, pos) <= r and math.abs(pr.Position.Y - pos.Y) < 40 then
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

-- 몬스터를 다른 자리로 옮긴다(루트 기준)
local function moveMonster(rec, rootCf: CFrame)
	local rel = rec.root.CFrame:ToObjectSpace(rec.model:GetPivot())
	rec.model:PivotTo(rootCf * rel)
end

---------------------------------------------------------------- 지형(형태만)
local GROUND = Color3.fromRGB(22, 18, 30)
local ROCK = Color3.fromRGB(40, 34, 52)
local PURPLE = Color3.fromRGB(150, 80, 220)
local TILE = Color3.fromRGB(46, 40, 58)
local CRACK = Color3.fromRGB(30, 26, 38)
local CRACK_TRAP = Color3.fromRGB(36, 26, 38) -- 아주 희미하게 붉은 금(설계)

local function randomIn(rng: Random, f, margin: number): Vector3
	local a = rng:NextNumber(0, math.pi * 2)
	local d = rng:NextNumber(0, f.r - margin)
	return O + f.c + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
end

local function wallRing(folder: Instance, center: Vector3, r: number, n: number, h: number, color: Color3)
	local seg = 2 * math.pi * r / n + 4
	for k = 1, n do
		local a = k / n * math.pi * 2
		part(folder, { Name = "Edge", Size = Vector3.new(8, h, seg), CFrame = CFrame.new(center + Vector3.new(math.cos(a) * r, h / 2 - 2, math.sin(a) * r)) * CFrame.Angles(0, -a, 0),
			Color = color, Material = Enum.Material.Slate, Transparency = 0.25 })
	end
end

-- 함정 다리: 안전한 길 하나(앞으로 가거나 같은 줄에서 옆으로만) + 나머지는 확률로 함정
local function rollBridge(land, rng: Random)
	local B = Floor10.BRIDGE
	local safe = {}
	local col = rng:NextInteger(1, B.cols)
	for j = 1, B.rows do
		safe[j] = {}
		safe[j][col] = true
		if j < B.rows then
			local nc = math.clamp(col + rng:NextInteger(-2, 2), 1, B.cols)
			for c = math.min(col, nc), math.max(col, nc) do
				safe[j][c] = true
			end
			col = nc
		end
	end
	for j, row in land.tiles do
		for i, t in row do
			t.trap = not safe[j][i] and rng:NextNumber() < B.trapRate
			t.part.Color = TILE
			t.part.Material = Enum.Material.Slate
			t.crack.Color = if t.trap then CRACK_TRAP else CRACK
		end
	end
end

local function build(rng: Random)
	local old = Workspace:FindFirstChild("Floor10")
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "Floor10"
	local R = Floor10.R
	local land = { folder = f, pools = {}, tiles = {} }
	part(f, { Name = "Ground", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, R * 2 + 40, R * 2 + 40), CFrame = CFrame.new(O + Vector3.new(0, -2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = GROUND, Material = Enum.Material.Slate })
	wallRing(f, O, R + 14, 40, 120, ROCK)
	-- 심연의 하늘: 높이 떠도는 보랏빛 점(형태만)
	for _ = 1, 36 do
		local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0, R)
		local at = O + Vector3.new(math.cos(a) * d, rng:NextNumber(90, 180), math.sin(a) * d)
		local sp = part(f, { Name = "Mote", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), CFrame = CFrame.new(at), Color = Color3.fromRGB(170, 120, 255), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
		if rng:NextNumber() < 0.2 then
			glow(sp, PURPLE, 50, 0.5)
		end
	end
	-- 도착
	local arrive = O + Floor10.ARRIVE
	local s = part(f, { Name = "ArriveStele", Size = Vector3.new(7, 11, 1.6), CFrame = CFrame.new(arrive + Vector3.new(0, 5.5, 12)), Color = ROCK, Material = Enum.Material.Slate })
	local rune = part(f, { Name = "Rune", Size = Vector3.new(4.6, 7, 0.2), CFrame = s.CFrame * CFrame.new(0, 0.4, -0.85), Color = PURPLE, Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
	glow(rune, PURPLE, 16, 1)
	DungeonRun.addWaitPrompt(s)
	land.start = CFrame.lookAt(arrive + Vector3.new(0, 4, 0), arrive + Vector3.new(0, 4, -10))
	-- 탐식의 둥지: 뼈 무더기·둥지 테두리(형태만)
	local N = Floor10.FIELDS.NEST
	for k = 1, 18 do
		local a = k / 18 * math.pi * 2
		local at = O + N.c + Vector3.new(math.cos(a) * (N.r - 6), 0, math.sin(a) * (N.r - 6))
		part(f, { Name = "NestSpike", Size = Vector3.new(2, rng:NextNumber(8, 16), 2), CFrame = CFrame.new(at + Vector3.new(0, 4, 0)) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), a, rng:NextNumber(-0.4, 0.4)), Color = Color3.fromRGB(200, 190, 170), Material = Enum.Material.Slate })
	end
	for _ = 1, 14 do
		local at = randomIn(rng, N, 12)
		part(f, { Name = "BonePile", Shape = Enum.PartType.Ball, Size = Vector3.new(6, 3, 6), CFrame = CFrame.new(at + Vector3.new(0, 0.2, 0)), Color = Color3.fromRGB(180, 168, 150), Material = Enum.Material.Slate, CanCollide = false })
	end
	-- 종말의 늪: 독웅덩이·죽은 나무
	local W = Floor10.FIELDS.SWAMP
	for k = 1, Floor10.SWAMP_POOL.n do
		local at = randomIn(rng, W, 26)
		local r = rng:NextNumber(9, 15)
		part(f, { Name = "VenomPool", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, r * 2, r * 2), CFrame = CFrame.new(at + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(70, 160, 60), Material = Enum.Material.Neon, Transparency = 0.25, CanCollide = false, CanQuery = false })
		table.insert(land.pools, { pos = at, r = r })
	end
	for _ = 1, 12 do
		local at = randomIn(rng, W, 8)
		part(f, { Name = "DeadTree", Size = Vector3.new(1.6, rng:NextNumber(12, 22), 1.6), CFrame = CFrame.new(at + Vector3.new(0, 7, 0)) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), 0, rng:NextNumber(-0.2, 0.2)), Color = Color3.fromRGB(40, 46, 34), Material = Enum.Material.Wood })
	end
	land.swamp = O + W.c
	-- 타락의 첨탑
	local P = Floor10.FIELDS.SPIRE
	local spire = part(f, { Name = "Spire", Size = Vector3.new(16, 90, 16), CFrame = CFrame.new(O + P.c + Vector3.new(0, 45, 0)) * CFrame.Angles(0, math.rad(45), 0), Color = Color3.fromRGB(16, 12, 24), Material = Enum.Material.Basalt })
	part(f, { Name = "SpireRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 40, 40), CFrame = CFrame.new(O + P.c + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = PURPLE, Material = Enum.Material.Neon, Transparency = 0.6, CanCollide = false, CanQuery = false })
	glow(spire, PURPLE, 40, 0.8)
	-- 북쪽을 막는 벽(가운데 다리만 열림) + 다리 옆 벽
	local B = Floor10.BRIDGE
	local half = B.cols * B.tile / 2
	local len = B.rows * B.tile
	local side = R + 20 - half
	for _, sx in { -1, 1 } do
		part(f, { Name = "Divider", Size = Vector3.new(side, 70, 6), CFrame = CFrame.new(O + Vector3.new(sx * (half + side / 2), 33, B.z0 + 3)), Color = ROCK, Material = Enum.Material.Slate })
		part(f, { Name = "BridgeWall", Size = Vector3.new(6, 70, len), CFrame = CFrame.new(O + Vector3.new(sx * (half + 3), 33, B.z0 - len / 2)), Color = ROCK, Material = Enum.Material.Slate })
	end
	-- 함정 타일 다리(원작: 심연의 문 근처 밟기만 해도 즉사하는 함정 타일)
	for j = 1, B.rows do
		land.tiles[j] = {}
		for i = 1, B.cols do
			local c = O + Vector3.new((i - (B.cols + 1) / 2) * B.tile, -0.3, B.z0 - (j - 0.5) * B.tile)
			local t = part(f, { Name = "Tile", Size = Vector3.new(B.tile - 0.3, 1, B.tile - 0.3), CFrame = CFrame.new(c), Color = TILE, Material = Enum.Material.Slate })
			local cr = part(f, { Name = "Crack", Size = Vector3.new(B.tile * 0.7, 0.06, 0.25), CFrame = CFrame.new(c + Vector3.new(0, 0.52, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), Color = CRACK, Material = Enum.Material.Slate, CanCollide = false, CanQuery = false })
			land.tiles[j][i] = { part = t, crack = cr, trap = false }
		end
	end
	rollBridge(land, rng)
	-- 군주의 제단
	local plaza = O + Floor10.PLAZA.c
	local PR = Floor10.PLAZA.r
	part(f, { Name = "LordDais", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, PR * 2, PR * 2), CFrame = CFrame.new(plaza + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(34, 26, 44), Material = Enum.Material.Slate })
	for k = 1, 8 do
		local a = k / 8 * math.pi * 2
		local at = plaza + Vector3.new(math.cos(a) * (PR - 4), 0, math.sin(a) * (PR - 4))
		part(f, { Name = "Brazier", Size = Vector3.new(2.4, 6, 2.4), CFrame = CFrame.new(at + Vector3.new(0, 3, 0)), Color = ROCK, Material = Enum.Material.Slate })
		local fl = part(f, { Name = "Flame", Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.2, 2.2), CFrame = CFrame.new(at + Vector3.new(0, 7, 0)), Color = PURPLE, Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
		glow(fl, PURPLE, 22, 1.2)
	end
	land.plaza = plaza
	-- 심연의 문: 창세보구 홈 여섯(모양만, 12-03 결정)
	local door = O + Floor10.DOOR
	for _, sx in { -1, 1 } do
		part(f, { Name = "DoorPillar", Size = Vector3.new(6, 42, 6), CFrame = CFrame.new(door + Vector3.new(sx * 15, 21, 0)), Color = ROCK, Material = Enum.Material.Slate })
	end
	part(f, { Name = "DoorLintel", Size = Vector3.new(36, 6, 7), CFrame = CFrame.new(door + Vector3.new(0, 44, 0)), Color = ROCK, Material = Enum.Material.Slate })
	local slab = part(f, { Name = "AbyssDoor", Size = Vector3.new(24, 40, 2), CFrame = CFrame.new(door + Vector3.new(0, 20, 0)), Color = Color3.fromRGB(14, 10, 22), Material = Enum.Material.Slate })
	land.doorRune = part(f, { Name = "DoorRune", Size = Vector3.new(20, 36, 0.2), CFrame = slab.CFrame * CFrame.new(0, 0, 1.1), Color = Color3.fromRGB(50, 30, 70), Material = Enum.Material.Glass, CanCollide = false, CanQuery = false })
	glow(land.doorRune, PURPLE, 30, 0.6)
	for k = 1, 6 do
		local a = math.rad(200 + (k - 1) * 28)
		part(f, { Name = "RelicSocket", Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.2, 2.2), CFrame = slab.CFrame * CFrame.new(math.cos(a) * 7, 8 + math.sin(a) * 7, 1.2), Color = Color3.fromRGB(40, 36, 50), Material = Enum.Material.Glass, CanCollide = false })
	end
	land.doorPrompt = prompt(slab, "들어가기", "심연의 문", 1, 3)
	land.doorFront = CFrame.lookAt(door + Vector3.new(0, 4, 9), door + Vector3.new(0, 4, 0)) -- 문을 보고 선다(문 손잡이 12 안, 카메라에 문이 들어와야 손잡이가 뜬다)
	f.Parent = Workspace
	return land
end

---------------------------------------------------------------- 몬스터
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

local G = Floor10.GILTHIGOS
local function track(rec)
	if rec.id == "Gilthigos" then
		-- [원죄 포식] 오오라(원작): 몸에 붙은 붉은 원(형태만)
		local aura = Instance.new("Part")
		aura.Name = "SinAura"
		aura.Shape = Enum.PartType.Cylinder
		aura.Size = Vector3.new(0.2, G.aura * 2, G.aura * 2)
		aura.Color = Color3.fromRGB(170, 40, 60)
		aura.Material = Enum.Material.Neon
		aura.Transparency = 0.8
		aura.CanCollide = false
		aura.CanQuery = false
		aura.CanTouch = false
		aura.Massless = true
		aura.CFrame = CFrame.new(Vector3.new(rec.root.Position.X, O.Y + 0.2, rec.root.Position.Z)) * CFrame.Angles(0, 0, math.pi / 2)
		local w = Instance.new("WeldConstraint")
		w.Part0 = rec.root
		w.Part1 = aura
		w.Parent = aura
		aura.Parent = rec.model
		specials[rec] = { next = os.clock() + G.every, stacks = 0 }
	elseif rec.id == "Kryptid" then
		specials[rec] = { next = os.clock() + 6 }
	end
end

local function spawnPack(land, field: string, at: Vector3, comp, gen: number)
	local rng = Random.new()
	local entries = {}
	for _, id in rollPack(rng, comp) do
		table.insert(entries, { id = id, pos = at + Vector3.new(rng:NextNumber(-10, 10), 2, rng:NextNumber(-10, 10)) })
	end
	local group = MonsterService.spawnMixed(entries, function()
		task.delay(120, function() -- 다 잡히면 잠시 뒤 다시(설계)
			if generation == gen then
				spawnPack(land, field, at, comp, gen)
			end
		end)
	end, { noNav = true })
	for _, rec in group.members do
		track(rec)
	end
end

-- [타락의 전조](크립티드, 원작 이름): 표식 → 터지며 어둠 피해 + 공포(설계)
local function precursor(rec, p: Player, mult: number)
	local pr = rootOf(p)
	if not pr then
		return
	end
	local at = Vector3.new(pr.Position.X, O.Y, pr.Position.Z)
	fxAll({ t = "zone", pos = at + Vector3.new(0, 0.3, 0), r = 7, color = PURPLE, hold = 2.5, dur = 0.2 })
	toP(p, { t = "note", text = "타락의 전조" })
	task.delay(2.5, function()
		if rec.dead then
			return
		end
		fxAll({ t = "burst", pos = at + Vector3.new(0, 2, 0), r = 7, color = PURPLE, dur = 0.6 })
		for _, q in playersNear(at, 7) do
			CombatService.damagePlayer(q, rec.def.atk * mult, at, { source = rec, magic = true, element = "dark" })
			if MonsterService.statusPlayer then
				MonsterService.statusPlayer(q, { fear = 1.5 })
			end
		end
	end)
end

local function specialTick(now: number)
	for rec, sp in specials do
		if rec.dead or not rec.model.Parent then
			specials[rec] = nil
			continue
		end
		if rec.id == "Gilthigos" and now >= sp.next then
			sp.next = now + G.every
			for _, p in playersNear(rec.root.Position, G.aura) do
				if DungeonRun.inRun(p) and math.random() < G.spitChance then
					local pr = rootOf(p)
					if pr then
						local ms, e = DungeonRun.spit(p, math.random(G.spitMs[1], G.spitMs[2]), G.essChance, pr.Position)
						if ms > 0 or e > 0 then
							fxAll({ t = "burst", pos = pr.Position, r = 3, color = Color3.fromRGB(200, 60, 80), dur = 0.4 })
							toP(p, { t = "note", text = if e > 0 then "원죄 포식 · 정수를 떨궜다" else "원죄 포식 · 마석을 뱉었다" })
						end
					end
				end
			end
		elseif rec.id == "Kryptid" and now >= sp.next and not rec.attacking then
			local who = playersNear(rec.root.Position, 40)
			if #who > 0 then
				sp.next = now + 11
				precursor(rec, who[math.random(#who)], 2.4)
			end
		end
	end
end

-- 원죄 포식(원작: 같은 마물을 먹는다, 먹으면 강해진다): 근처에서 몬스터가 쓰러지면 길티고스가 먹어 치운다
local function devour(dead)
	if dead.id == "Gilthigos" then
		return
	end
	for rec, sp in specials do
		if rec.id == "Gilthigos" and not rec.dead and flat(rec.root.Position, dead.root.Position) <= G.devourR then
			setHp(rec, rec.hp + rec.def.hp * G.devourHeal)
			if sp.stacks < G.devourMax then
				sp.stacks += 1
				local d = table.clone(rec.def)
				d.atk *= 1 + G.devourAtk
				rec.def = d
				pcall(function()
					rec.model:ScaleTo(rec.model:GetScale() * 1.08)
				end)
			end
			fxAll({ t = "burst", pos = dead.root.Position, r = 5, color = Color3.fromRGB(170, 40, 60), dur = 0.5 })
			for _, p in playersNear(rec.root.Position, 50) do
				toP(p, { t = "note", text = "길티고스가 먹어 치웠다" })
			end
			return
		end
	end
end

---------------------------------------------------------------- 스닉투라(원작 1등급, 수치·타이밍 설계)
local startSnigtura, startNoctar -- 아래
local spawnLord

local function spawnBoss(land, key: string, gen: number)
	local id, at = "Snigtura", land.swamp
	local rec = MonsterService.spawn(id, at, false)
	if not rec then
		return
	end
	rec.home = at
	rec.floor10 = key
	bosses[key] = rec
	task.spawn(startSnigtura, land, rec, gen)
	return rec
end

startSnigtura = function(land, rec, gen)
	local GREEN = Color3.fromRGB(110, 220, 90)
	local now0 = os.clock()
	local nextSeed, nextPrecursor = now0 + 8, math.huge
	local regenUntil, huiUntil = 0, 0
	local willDone, huiDone = false, false
	local baseDef = rec.def
	local warned: { [Player]: boolean } = {}
	while not rec.dead and generation == gen do
		task.wait(0.25)
		local now = os.clock()
		local who = playersNear(rec.root.Position, 70)
		local frac = rec.hp / rec.def.hp
		-- [형태 변환] → [불멸의 의지](원작: 자연 재생력 +1000): 체력 반 아래로 처음 떨어지면 20초 동안 빠르게 재생
		if not willDone and frac <= 0.5 then
			willDone = true
			regenUntil = now + 20
			nextPrecursor = now + 5
			for _, p in who do
				toP(p, { t = "note", text = "형태 변환 · 불멸의 의지" })
			end
		end
		if now < regenUntil and now >= huiUntil then
			setHp(rec, rec.hp + rec.def.hp * 0.008 * 0.25)
		end
		-- [회광반조](원작): 체력 10% 미만 → 능력치 2배·상태 이상 면역, 생명력이 계속 줄고 1분 동안 움직이지 못한다
		if not huiDone and frac < 0.1 then
			huiDone = true
			huiUntil = now + 60
			regenUntil = 0
			local d = table.clone(baseDef)
			d.atk *= 2
			d.def *= 2
			d.speed = 0
			rec.def = d
			fxAll({ t = "burst", pos = rec.root.Position, r = 14, color = GREEN, dur = 0.8 })
			for _, p in who do
				toP(p, { t = "note", text = "회광반조" })
			end
		end
		if huiUntil > 0 then
			if now < huiUntil then
				rec.status = {}
				rec.hum.WalkSpeed = 0
				local cut = rec.def.hp * 0.0012 * 0.25
				if rec.hp - cut <= 1 then
					MonsterService.damage(rec, rec.hp + 1, nil, false)
					break
				end
				setHp(rec, rec.hp - cut)
			else
				huiUntil = 0
				rec.def = baseDef
			end
		end
		if #who == 0 then
			continue
		end
		-- [멸망의 씨앗](원작): 반경 안 무작위 적 하나에 피할 수 없는 일격
		if now >= nextSeed then
			nextSeed = now + (if now < huiUntil then 6 else 11)
			local p = who[math.random(#who)]
			local pr = rootOf(p)
			if pr then
				fxAll({ t = "zone", pos = Vector3.new(pr.Position.X, O.Y + 0.3, pr.Position.Z), r = 3, color = GREEN, hold = 1.2, dur = 0.2 })
				toP(p, { t = "note", text = "멸망의 씨앗" })
				task.delay(1.2, function()
					local pr2 = rootOf(p)
					if rec.dead or not pr2 or flat(pr2.Position, rec.root.Position) > 80 then
						return
					end
					fxAll({ t = "burst", pos = pr2.Position, r = 4, color = GREEN, dur = 0.5 })
					CombatService.damagePlayer(p, rec.def.atk * 2.0, rec.root.Position, { source = rec, sure = true, magic = true, element = "poison" })
				end)
			end
		end
		if now >= nextPrecursor then
			nextPrecursor = now + 16
			precursor(rec, who[math.random(#who)], 2.2)
		end
		-- [치명적인 중독](원작: 체력 20% 이하 적에게 중독 효과 8배) → 중독된 채 20% 이하면 초당 최대 체력 3%
		for _, p in who do
			local hum = humOf(p)
			if hum and hum.MaxHealth > 0 and hum.Health > 0 and hum.Health / hum.MaxHealth <= 0.2 and CombatService.isPoisoned(p) then
				CombatService.damagePlayer(p, hum.MaxHealth * 0.03 * 0.25, nil, { trap = true, sure = true, magic = true, element = "poison" })
				if not warned[p] then
					warned[p] = true
					toP(p, { t = "note", text = "치명적인 중독" })
				end
			end
		end
	end
end

---------------------------------------------------------------- 계층군주 녹타르(기획서 오리지널, 패턴 설계)
startNoctar = function(land, rec, gen)
	local phase = 1
	local now0 = os.clock()
	local nextVoid, nextGate, nextShade = now0 + 8, now0 + 14, math.huge
	local shades = {}
	local P = land.plaza
	while not rec.dead and generation == gen do
		task.wait(0.25)
		local now = os.clock()
		local who = {}
		for _, p in playersNear(P, Floor10.PLAZA.r + 40) do
			local pr = rootOf(p)
			if pr and Floor10.fieldAt(pr.Position) == "DOOR" and pr.Position.Z - O.Z < Floor10.BRIDGE.z0 - Floor10.BRIDGE.rows * Floor10.BRIDGE.tile then -- 다리 위는 건드리지 않는다
				table.insert(who, p)
			end
		end
		local frac = rec.hp / rec.def.hp
		if phase == 1 and frac <= 0.66 then
			phase = 2
			nextShade = now
			for _, p in who do
				toP(p, { t = "note", text = "녹타르 · 2페이즈" })
			end
		elseif phase == 2 and frac <= 0.33 then
			phase = 3
			local d = table.clone(rec.def)
			d.speed *= 1.2
			d.atk *= 1.15
			rec.def = d
			fxAll({ t = "burst", pos = rec.root.Position, r = 16, color = PURPLE, dur = 0.8 })
			for _, p in who do
				toP(p, { t = "shake", power = 0.5, dur = 1.5 })
				toP(p, { t = "note", text = "녹타르 · 3페이즈" })
			end
		end
		if #who == 0 then
			continue
		end
		-- [공허 붕괴]: 반경 8m 를 끌어당긴 뒤 3초 후 폭발
		if now >= nextVoid and not rec.attacking then
			nextVoid = now + (if phase == 3 then 9 else 13)
			local tr = rootOf(who[math.random(#who)])
			if tr then
				local c = Vector3.new(tr.Position.X, O.Y, tr.Position.Z)
				fxAll({ t = "zone", pos = c + Vector3.new(0, 0.3, 0), r = 8, color = PURPLE, hold = 3, dur = 0.2 })
				for _, p in who do
					toP(p, { t = "note", text = "공허 붕괴" })
				end
				task.spawn(function()
					for _ = 1, 6 do
						task.wait(0.5)
						if rec.dead then
							return
						end
						for _, p in playersNear(c, 16) do
							local pr = rootOf(p)
							local gap = pr and flat(pr.Position, c) or 0
							if pr and gap > 2 then
								toP(p, { t = "dash", dir = flatDir(c - pr.Position), dist = math.min(3, gap - 1.5), dur = 0.3 })
							end
						end
					end
					fxAll({ t = "burst", pos = c + Vector3.new(0, 2, 0), r = 8, color = PURPLE, dur = 0.7 })
					for _, p in playersNear(c, 8) do
						CombatService.damagePlayer(p, rec.def.atk * 4.5, c, { source = rec, magic = true, element = "dark", knock = 10 })
					end
				end)
			end
		end
		-- [심연의 문]: 등 뒤로 순간이동해 내려찍는다
		if now >= nextGate and not rec.attacking then
			nextGate = now + (if phase == 3 then 8 else 12)
			local tr = rootOf(who[math.random(#who)])
			if tr then
				fxAll({ t = "burst", pos = rec.root.Position, r = 6, color = PURPLE, dur = 0.4 })
				local back = flatDir(tr.CFrame.LookVector)
				local at = Vector3.new(tr.Position.X, rec.root.Position.Y, tr.Position.Z) - back * 7
				moveMonster(rec, CFrame.lookAt(at, Vector3.new(tr.Position.X, at.Y, tr.Position.Z)))
				rec.attacking = true
				rec.hum:MoveTo(at)
				local hitAt = Vector3.new(tr.Position.X, O.Y, tr.Position.Z)
				fxAll({ t = "zone", pos = hitAt + Vector3.new(0, 0.3, 0), r = 7, color = PURPLE, hold = 0.7, dur = 0.2 })
				task.delay(0.7, function()
					rec.attacking = false
					if rec.dead then
						return
					end
					fxAll({ t = "burst", pos = hitAt + Vector3.new(0, 2, 0), r = 7, color = PURPLE, dur = 0.5 })
					for _, p in playersNear(hitAt, 7) do
						CombatService.damagePlayer(p, rec.def.atk * 2.6, hitAt, { source = rec, magic = true, element = "dark", stagger = 0.6, knock = 12 })
					end
				end)
			end
		end
		-- [그림자 분신](2페이즈부터)
		if phase >= 2 and now >= nextShade then
			nextShade = now + 30
			for i = #shades, 1, -1 do
				if shades[i].dead then
					table.remove(shades, i)
				end
			end
			for k = 1, math.min(2, 4 - #shades) do
				local a = k * math.pi + math.random()
				local sh = MonsterService.spawn("NoctarShade", rec.root.Position + Vector3.new(math.cos(a) * 10, 0, math.sin(a) * 10), false)
				if sh then
					table.insert(shades, sh)
				end
			end
		end
	end
	for _, sh in shades do
		if not sh.dead then
			MonsterService.remove(sh)
		end
	end
end

-- 녹타르 등장 연출(12-04, 설계): 녹타르는 제단 아래 잠들어 있다가 누군가 함정 다리를 건너 제단에 들어서면 깨어난다
--   원작 계층군주는 「특정 소환 조건이 충족됐을 때 등장하는 필드 보스」 → 우리 조건 = 제단에 발을 들임
--   땅울림 → 제단에 보랏빛 원과 하늘에서 내리꽂는 기둥 → 이름 표(「10층 계층군주 · 녹타르」) → 터지며 모습을 드러낸다(1.5초 무적)
local lordWaiting = nil :: { land: any, gen: number }?

local function atAltar(land, pr: BasePart): boolean
	return flat(pr.Position, land.plaza) <= Floor10.PLAZA.r + 40
		and Floor10.fieldAt(pr.Position) == "DOOR"
		and pr.Position.Z - O.Z < Floor10.BRIDGE.z0 - Floor10.BRIDGE.rows * Floor10.BRIDGE.tile -- 다리 위는 아직
end

local function wakeLord(land, gen: number)
	local at = land.plaza + Vector3.new(0, 2, 0)
	local rec = MonsterService.spawn("Noctar", at, false)
	if not rec then
		return nil
	end
	rec.home = at
	rec.floor10 = "LORD"
	bosses.LORD = rec
	task.spawn(startNoctar, land, rec, gen)
	return rec
end

local function lordIntro(land, gen: number)
	local P = land.plaza
	local near = playersNear(P, Floor10.PLAZA.r + 80)
	for _, p in near do
		toP(p, { t = "shake", power = 0.35, dur = 3 })
		toP(p, { t = "intro", title = "10층 계층군주", name = "녹타르", color = PURPLE })
	end
	fxAll({ t = "zone", pos = P + Vector3.new(0, 0.3, 0), r = 14, color = PURPLE, hold = 2.6, dur = 0.3 })
	fxAll({ t = "beam", a = P + Vector3.new(0, 90, 0), b = P, w = 5, h = 5, color = PURPLE, hold = 2.4, dur = 0.5 })
	task.wait(2.6)
	if generation ~= gen then
		return
	end
	fxAll({ t = "burst", pos = P + Vector3.new(0, 3, 0), r = 16, color = PURPLE, dur = 0.9 })
	for _, p in playersNear(P, Floor10.PLAZA.r + 80) do
		toP(p, { t = "shake", power = 0.7, dur = 1.2 })
	end
	local rec = wakeLord(land, gen)
	if rec then
		rec.immune = true
		task.delay(1.5, function()
			rec.immune = nil
		end)
	end
end

-- 잠든 녹타르: 제단에 누가 들어서면 깨운다(tick 에서)
local function lordTick()
	local w = lordWaiting
	if not w or w.gen ~= generation then
		return
	end
	for _, p in playersNear(w.land.plaza, Floor10.PLAZA.r + 40) do
		local pr = rootOf(p)
		if pr and atAltar(w.land, pr) then
			lordWaiting = nil
			task.spawn(lordIntro, w.land, w.gen)
			return
		end
	end
end

spawnLord = function(land, gen: number)
	bosses.LORD = nil
	lordWaiting = { land = land, gen = gen }
	land.doorRune.Color = Color3.fromRGB(50, 30, 70)
	land.doorRune.Material = Enum.Material.Glass
	return true
end

local function populate(land, gen: number)
	local rng = Random.new()
	for field, cfg in Floor10.PACKS do
		local f = Floor10.FIELDS[field]
		for k = 1, cfg.count do
			local at = randomIn(rng, f, 24)
			if field == "SPIRE" and flat(at, O + f.c) < 16 then
				at += Vector3.new(30, 0, 0)
			end
			spawnPack(land, field, at, cfg.comp[(k - 1) % #cfg.comp + 1], gen)
		end
	end
	spawnBoss(land, "SNIGTURA", gen)
	spawnLord(land, gen)
end

-- 녹타르를 쓰러뜨리면: 피해를 준 사람들이 한 무리(AbyssKey) — 심연의 문을 열 수 있다
local function onKill(rec, damagers)
	local land = Floor10Service.land
	if not land or not rec.root or not Floor10.contains(rec.root.Position) then
		return
	end
	devour(rec)
	local key = rec.floor10
	if not key then
		return
	end
	local gen = generation
	if key == "LORD" then
		keySeq += 1
		local k = "K" .. keySeq
		for p, dmg in damagers do
			if p.Parent and dmg > 0 then
				p:SetAttribute("AbyssKey", k)
				AchievementService.unlock(p, "firstLord")
				toP(p, { t = "note", text = "심연의 문이 열렸다" })
			end
		end
		land.doorRune.Color = PURPLE
		land.doorRune.Material = Enum.Material.Neon
		for _, p in playersNear(land.plaza, 200) do
			toP(p, { t = "shake", power = 0.6, dur = 2 })
		end
		task.delay(Floor10.LORD_RESPAWN, function()
			if generation == gen then
				rollBridge(land, Random.new())
				spawnLord(land, gen)
			end
		end)
	else
		task.delay(Floor10.BOSS_RESPAWN, function()
			if generation == gen then
				spawnBoss(land, key, gen)
			end
		end)
	end
end

---------------------------------------------------------------- 심연의 방(무리마다 따로)
local R = Floor10.ROOM
local function playersInRoom(room): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		local pr = rootOf(p)
		if pr and Floor10.roomAt(pr.Position) == room.slot then
			table.insert(out, p)
		end
	end
	return out
end

local function setHalf(room, s: number, a: Color3?, b: Color3?, lit: boolean)
	local ind = room.ind[s]
	ind[1].Color = a or Color3.fromRGB(30, 28, 36)
	ind[2].Color = b or a or Color3.fromRGB(30, 28, 36)
	ind[1].Material = if lit then Enum.Material.Neon elseif a then Enum.Material.Glass else Enum.Material.Slate
	ind[2].Material = ind[1].Material
end

-- 다음 칸이 벽화에 안 보이는 칸(4·5번째)이면 후보 둘을 반쪽씩 보여 준다(설계)
local function showCandidates(room)
	local s = room.step + 1
	if s > R.seqLen or s <= R.shown then
		return
	end
	local truth = room.seq[s]
	local decoy
	repeat
		decoy = math.random(1, #Floor10.PILLARS)
	until decoy ~= truth
	room.cand[s] = { truth = truth, decoy = decoy }
	local A, B = Floor10.PILLARS[truth].color, Floor10.PILLARS[decoy].color
	if math.random() < 0.5 then
		A, B = B, A
	end
	setHalf(room, s, A, B, false)
end

local function destroyRoom(room)
	rooms[room.key] = nil
	if room.folder then
		room.folder:Destroy()
	end
end

local function solve(room)
	room.solved = true
	local who = playersInRoom(room)
	fxAll({ t = "burst", pos = room.origin + Vector3.new(0, 4, 0), r = 30, color = Color3.fromRGB(230, 210, 255), dur = 1.2 })
	for _, p in who do
		toP(p, { t = "shake", power = 0.4, dur = 2 })
		toP(p, { t = "note", text = "심연을 넘었다" })
		AchievementService.unlock(p, "floor10Clear")
	end
	task.delay(R.clearDelay, function()
		for _, p in playersInRoom(room) do
			p:SetAttribute("AbyssKey", nil)
			DungeonRun.finish(p, "clear")
		end
		destroyRoom(room)
	end)
end

local function press(room, p: Player, k: number)
	if room.solved or room.busy then
		return
	end
	local pr = rootOf(p)
	if not pr or Floor10.roomAt(pr.Position) ~= room.slot then
		return
	end
	local s = room.step + 1
	local col = Floor10.PILLARS[k].color
	local gem = room.gems[k]
	gem.Material = Enum.Material.Neon
	task.delay(0.5, function()
		if gem.Parent then
			gem.Material = Enum.Material.Glass
		end
	end)
	if room.seq[s] == k then
		room.step = s
		setHalf(room, s, col, col, true)
		for _, q in playersInRoom(room) do
			toP(q, { t = "note", text = string.format("문장 %d/%d", s, R.seqLen) })
		end
		if s >= R.seqLen then
			solve(room)
		else
			showCandidates(room)
		end
		return
	end
	-- 틀림: 실패할수록 대가가 커진다(원작: 최대 파티 전멸) — 25% → 50% → 전원 즉사(설계)
	room.fails += 1
	room.busy = true
	task.delay(1.5, function()
		room.busy = false
	end)
	local frac = R.penalties[math.min(room.fails, #R.penalties)]
	local c = room.cand[s]
	if c and k == c.decoy then -- 틀린 후보는 지운다
		setHalf(room, s, Floor10.PILLARS[c.truth].color, nil, false)
	end
	fxAll({ t = "burst", pos = room.origin + Vector3.new(0, 3, 0), r = R.r, color = Color3.fromRGB(90, 20, 60), dur = 0.8 })
	for _, q in playersInRoom(room) do
		local hum = humOf(q)
		toP(q, { t = "shake", power = 0.5, dur = 1 })
		toP(q, { t = "note", text = if frac >= 1 then "심연이 삼켰다" else string.format("틀렸다 · 생명력 −%d%%", frac * 100) })
		if hum and hum.Health > 0 and not q:GetAttribute("DevGod") then
			CombatService.loseHp(q, hum, hum.MaxHealth * frac + (if frac >= 1 then 1 else 0))
		end
	end
end

local function buildRoom(key: string)
	local slot = nil
	local used = {}
	for _, rm in rooms do
		used[rm.slot] = true
	end
	for k = 1, #Floor10.ROOM_SLOTS do
		if not used[k] then
			slot = k
			break
		end
	end
	if not slot then
		return nil
	end
	local o = Floor10.ROOM_SLOTS[slot]
	local folder = Instance.new("Folder")
	folder.Name = "AbyssRoom" .. slot
	local room = { key = key, slot = slot, origin = o, folder = folder, step = 0, fails = 0, solved = false, busy = false,
		seq = {}, cand = {}, ind = {}, gems = {}, nextShow = 0, showing = false, emptySince = nil }
	local prev = 0
	for s = 1, R.seqLen do
		local v
		repeat
			v = math.random(1, #Floor10.PILLARS)
		until v ~= prev
		room.seq[s] = v
		prev = v
	end
	part(folder, { Name = "Floor", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, R.r * 2 + 10, R.r * 2 + 10), CFrame = CFrame.new(o + Vector3.new(0, -2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(30, 24, 40), Material = Enum.Material.Slate })
	wallRing(folder, o, R.r + 6, 24, 60, ROCK)
	-- 관측의 원: 서 있으면 벽화가 앞 세 문장을 비춘다
	room.eye = part(folder, { Name = "ObserveCircle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 8, 8), CFrame = CFrame.new(o + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(200, 190, 255), Material = Enum.Material.Neon, Transparency = 0.4, CanCollide = false, CanQuery = false })
	-- 벽화(북쪽)
	local mural = part(folder, { Name = "Mural", Size = Vector3.new(34, 18, 1), CFrame = CFrame.new(o + Vector3.new(0, 12, -(R.r - 2))), Color = Color3.fromRGB(26, 20, 34), Material = Enum.Material.Slate })
	room.gem = part(folder, { Name = "MuralGem", Shape = Enum.PartType.Ball, Size = Vector3.new(5, 5, 5), CFrame = mural.CFrame * CFrame.new(0, 3.5, 0.8), Color = Color3.fromRGB(40, 36, 50), Material = Enum.Material.Glass, CanCollide = false })
	room.light = glow(room.gem, Color3.new(1, 1, 1), 30, 0)
	for s = 1, R.seqLen do
		local base = mural.CFrame * CFrame.new((s - (R.seqLen + 1) / 2) * 5.6, -4.5, 0.6)
		local a = part(folder, { Name = "Step", Size = Vector3.new(1.9, 3.8, 0.4), CFrame = base * CFrame.new(-0.98, 0, 0), Color = Color3.fromRGB(30, 28, 36), Material = Enum.Material.Slate, CanCollide = false })
		local b = part(folder, { Name = "Step", Size = Vector3.new(1.9, 3.8, 0.4), CFrame = base * CFrame.new(0.98, 0, 0), Color = Color3.fromRGB(30, 28, 36), Material = Enum.Material.Slate, CanCollide = false })
		room.ind[s] = { a, b }
	end
	-- 문장 기둥 여섯
	for k, pd in Floor10.PILLARS do
		local ang = math.rad(90 + (k - 0.5) * 60) -- 남쪽 반원 + 양옆(북쪽 벽화 앞은 비운다)
		local at = o + Vector3.new(math.cos(ang) * R.pillarR, 0, math.sin(ang) * R.pillarR)
		local pl = part(folder, { Name = "Pillar", Size = Vector3.new(4, 16, 4), CFrame = CFrame.new(at + Vector3.new(0, 8, 0)), Color = Color3.fromRGB(44, 38, 54), Material = Enum.Material.Slate })
		local gem = part(folder, { Name = "PillarGem", Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), CFrame = CFrame.new(at + Vector3.new(0, 17.6, 0)), Color = pd.color, Material = Enum.Material.Glass, CanCollide = false })
		glow(gem, pd.color, 12, 0.6)
		room.gems[k] = gem
		local pr = prompt(pl, "누르기", pd.name, 0.5, 3)
		pr.Triggered:Connect(function(p)
			press(room, p, k)
		end)
	end
	-- 돌아가기(문 앞으로) — 무리를 다시 모을 때
	part(folder, { Name = "ReturnPad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 6, 6), CFrame = CFrame.new(o + Vector3.new(0, 0.2, R.r - 6)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(90, 80, 110), Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false })
	local backPost = part(folder, { Name = "ReturnPost", Size = Vector3.new(1.4, 5, 1.4), CFrame = CFrame.new(o + Vector3.new(0, 2.5, R.r - 2)), Color = ROCK, Material = Enum.Material.Slate })
	local bp = prompt(backPost, "돌아가기", "문 앞", 1)
	bp.Triggered:Connect(function(p)
		local land = Floor10Service.land
		if land and not room.solved then
			teleport(p, land.doorFront)
		end
	end)
	local roomsFolder = Workspace:FindFirstChild("Floor10Rooms")
	if not roomsFolder then
		roomsFolder = Instance.new("Folder")
		roomsFolder.Name = "Floor10Rooms"
		roomsFolder.Parent = Workspace
	end
	folder.Parent = roomsFolder
	rooms[key] = room
	return room
end

local function roomEntry(room): CFrame
	local at = room.origin + Vector3.new(0, 4, R.r - 12)
	return CFrame.lookAt(at, at + Vector3.new(0, 0, -10))
end

-- 벽화가 앞 세 문장을 차례로 비춘다
local function showMural(room)
	room.showing = true
	task.spawn(function()
		for s = 1, R.shown do
			if not room.gem.Parent then
				return
			end
			local col = Floor10.PILLARS[room.seq[s]].color
			room.gem.Color = col
			room.gem.Material = Enum.Material.Neon
			room.light.Color = col
			room.light.Brightness = 2
			task.wait(0.8)
			room.gem.Color = Color3.fromRGB(40, 36, 50)
			room.gem.Material = Enum.Material.Glass
			room.light.Brightness = 0
			task.wait(0.35)
		end
		room.nextShow = os.clock() + 3
		room.showing = false
	end)
end

function Floor10Service.enterRoom(player: Player, key: string): boolean
	local room = rooms[key] or buildRoom(key)
	if not room then
		notify(player, "심연의 문이 닫혀 있다", "warn")
		return false
	end
	teleport(player, roomEntry(room))
	return true
end

local function roomTick(now: number)
	for key, room in rooms do
		local who = playersInRoom(room)
		if #who == 0 then
			room.emptySince = room.emptySince or now
			if now - room.emptySince > 60 and not room.solved then
				destroyRoom(room)
			end
			continue
		end
		room.emptySince = nil
		if not room.showing and now >= room.nextShow and not room.solved then
			for _, p in who do
				local pr = rootOf(p)
				if pr and flat(pr.Position, room.origin) <= 4.5 then
					showMural(room)
					break
				end
			end
		end
	end
end

---------------------------------------------------------------- 만들기·들어오기
function Floor10Service.generate()
	generation += 1
	local gen = generation
	for _, rm in rooms do
		destroyRoom(rm)
	end
	table.clear(specials)
	local land = build(Random.new())
	Floor10Service.land = land
	land.doorPrompt.Triggered:Connect(function(p)
		local key = p:GetAttribute("AbyssKey")
		if not key then
			notify(p, "계층군주를 쓰러뜨려야 열린다", "warn")
			return
		end
		Floor10Service.enterRoom(p, key)
	end)
	populate(land, gen)
	print("[Floor10] 생성 완료")
	return land
end

function Floor10Service.enter(player: Player): boolean
	local land = Floor10Service.land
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
	DungeonRun.setFloor(player, 10, nil)
	return true
end

-- 디버그
function Floor10Service.fieldSpot(field: string): CFrame?
	local land = Floor10Service.land
	if not land then
		return nil
	end
	local B = Floor10.BRIDGE
	if field == "BRIDGE" then
		return CFrame.lookAt(O + Vector3.new(0, 4, B.z0 + 10), O + Vector3.new(0, 4, B.z0 - 10))
	elseif field == "PLAZA" then
		return CFrame.new(land.plaza + Vector3.new(0, 4, 30))
	elseif field == "DOOR" then
		return land.doorFront
	elseif field == "SWAMP" then
		return CFrame.new(land.swamp + Vector3.new(-60, 4, 0))
	end
	local f = Floor10.FIELDS[field]
	return if f then CFrame.new(O + f.c + Vector3.new(0, 5, 0)) else land.start
end
function Floor10Service.giveKey(player: Player): string
	keySeq += 1
	local k = "K" .. keySeq
	player:SetAttribute("AbyssKey", k)
	return k
end
function Floor10Service.room(key: string)
	return rooms[key]
end
function Floor10Service.respawnLord(): boolean
	local land = Floor10Service.land
	local old = bosses.LORD
	if not land or (old and not old.dead) then
		return false
	end
	spawnLord(land, generation)
	return true
end
function Floor10Service.isTrap(j: number, i: number): boolean
	local land = Floor10Service.land
	return land and land.tiles[j] and land.tiles[j][i] and land.tiles[j][i].trap or false
end

---------------------------------------------------------------- 필드 감시
local function tileAt(land, pos: Vector3)
	local B = Floor10.BRIDGE
	local d = pos - O
	local half = B.cols * B.tile / 2
	if math.abs(d.X) >= half or d.Z > B.z0 or d.Z < B.z0 - B.rows * B.tile or d.Y > 7 then
		return nil
	end
	local i = math.clamp(math.floor((d.X + half) / B.tile) + 1, 1, B.cols)
	local j = math.clamp(math.floor((B.z0 - d.Z) / B.tile) + 1, 1, B.rows)
	return land.tiles[j][i]
end

local function tick(dt: number)
	local land = Floor10Service.land
	if not land then
		return
	end
	local now = os.clock()
	specialTick(now)
	roomTick(now)
	lordTick()
	for _, player in Players:GetPlayers() do
		local st = state[player]
		if not st then
			st = { field = nil, poolT = 0 }
			state[player] = st
		end
		local r = rootOf(player)
		if not r then
			continue
		end
		-- 바닥 아래로 떨어지면: 층은 도착 지점, 방은 방 입구로
		if r.Position.Y < O.Y - 60 and flat(r.Position, O) <= Floor10.R + 40 then
			teleport(player, land.start)
			continue
		end
		local fellRoom = false
		for k, o in Floor10.ROOM_SLOTS do
			if r.Position.Y < o.Y - 40 and flat(r.Position, o) <= R.r + 20 then
				for _, rm in rooms do
					if rm.slot == k then
						teleport(player, roomEntry(rm))
					end
				end
				fellRoom = true
			end
		end
		if fellRoom then
			continue
		end
		local field = Floor10.fieldAt(r.Position)
		if field ~= st.field then
			st.field = field
			player:SetAttribute("Floor10Field", field)
			if field and DungeonRun.inRun(player) then
				player:SetAttribute("RunFloorName", Floor10.runName(field))
			end
		end
		if not field then
			continue
		end
		-- 함정 타일(원작: 밟기만 해도 즉사)
		if field == "DOOR" then
			local t = tileAt(land, r.Position)
			if t and t.trap then
				t.part.Color = Color3.fromRGB(120, 20, 30)
				t.part.Material = Enum.Material.Neon
				fxAll({ t = "burst", pos = t.part.Position + Vector3.new(0, 2, 0), r = 5, color = Color3.fromRGB(200, 30, 40), dur = 0.6 })
				local hum = humOf(player)
				if hum and hum.Health > 0 then
					toP(player, { t = "note", text = "함정 타일" })
					CombatService.damagePlayer(player, hum.MaxHealth * 100, nil, { trap = true, sure = true })
				end
			end
		end
		-- 종말의 늪 독웅덩이(설계)
		if field == "SWAMP" and now >= st.poolT then
			for _, pool in land.pools do
				if flat(r.Position, pool.pos) <= pool.r and r.Position.Y - pool.pos.Y < 6 then
					st.poolT = now + 0.5
					local hum = humOf(player)
					if hum then
						CombatService.damagePlayer(player, hum.MaxHealth * Floor10.SWAMP_POOL.dmg, nil, { trap = true, magic = true, element = "poison" })
						if MonsterService.statusPlayer then
							MonsterService.statusPlayer(player, { poison = { dps = hum.MaxHealth * Floor10.SWAMP_POOL.poison, dur = 4 } })
						end
					end
					break
				end
			end
		end
	end
end

function Floor10Service.start()
	Floor10Service.generate()
	table.insert(MonsterService.killListeners, onKill)
	task.spawn(function()
		while true do
			task.wait(0.2)
			local ok, err = pcall(tick, 0.2)
			if not ok then
				warn("[Floor10] 오류:", err)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		state[p] = nil
	end)
end

return Floor10Service
