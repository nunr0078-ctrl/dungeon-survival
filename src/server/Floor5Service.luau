-- 5층 대마경 (원작 근거·설계 구분은 Config/Floor5.luau 머리말)
--   4층 10단계 5층 포탈 → 가운데 스타트 포인트(안전지대). 처음 오면 업적 「5층 도달」
--   필드마다 자리한 거울에서 몬스터가 리젠되어 협곡으로 풀려난다(원작). 길이 끊긴 곳은 로프
--   지옥불 협곡: [잿불낙인] · 용암 낭떠러지 · 가장 깊은 원반에 이프리트(필드 보스) · 드물게 밀라로든(잡으면 거울 → 불의 거울)
--   망령의 협곡: [지박령] · 땅울림(낙석) · 가장 깊은 원반에 소울이터 — 잡아야 6층 포탈이 열린다(원작)
-- 플레이어 속성(클라이언트가 씀): Floor5Field(START·HELLFIRE·WRAITH·FROST·LAVA·ASH·MIRROR)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor5 = require(ReplicatedStorage.Shared.Config.Floor5)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MonsterService = require(script.Parent.MonsterService)
local CombatService = require(script.Parent.CombatService)
local AchievementService = require(script.Parent.AchievementService)
local Gen = require(script.Parent.Floor5Generator)
local DungeonRun = require(script.Parent.DungeonRunService)
local PortalGate = require(script.Parent.PortalGate)

local Floor5Service = {}
Floor5Service.land = nil :: any
Floor5Service.mirror = nil :: any -- Floor5Mirror: enter(players, at) — 히든 필드 불의 거울
Floor5Service.onSixthFloor = nil :: ((Player) -> boolean)? -- 6층 대해(Floor6Service)
local generation = 0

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
Floor5Service.prompt = prompt

-- 멀리 순간이동: 바닥을 먼저 불러온다(README 성능 규칙 8)
local function teleport(player: Player, cf: CFrame)
	local ch = player.Character
	if not ch then
		return
	end
	pcall(player.RequestStreamAroundAsync, player, cf.Position, 3)
	ch:PivotTo(cf)
	Remotes.RunEvent:FireClient(player, { t = "face", look = cf.LookVector })
	Remotes.CombatEvent:FireClient(player, { t = "fade", dur = 0.6 })
end
Floor5Service.teleport = teleport

---------------------------------------------------------------- 스타트 포인트(안전지대)
local function inStart(pos: Vector3): boolean
	local land = Floor5Service.land
	return land ~= nil and flat(pos, land.startPos) <= Floor5.START_R and math.abs(pos.Y - land.startPos.Y) < 20
end
table.insert(MonsterService.safeChecks, inStart)

---------------------------------------------------------------- 거울에서 리젠되는 무리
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

-- 풀려나기: 거울 앞에서 생겨나 협곡의 칸으로 걸어 나간다(집 = 그 칸)
local function release(land, recs, mirror)
	if #mirror.out == 0 then
		return
	end
	local goal = mirror.out[land.rng:NextInteger(1, #mirror.out)]
	for i, rec in recs do
		local a = i / math.max(1, #recs) * math.pi * 2
		rec.home = goal + Vector3.new(math.cos(a) * 4, 0, math.sin(a) * 4)
		rec.nextWander = os.clock() + 0.5
	end
end

local milarodon = nil -- 한 번에 하나(희귀종)

local function spawnMilarodon(land, mirror)
	local rec = MonsterService.spawn("Milarodon", land.groundAt(mirror.pos), false)
	if rec then
		rec.nav = land.nav
		milarodon = rec
		release(land, { rec }, mirror)
	end
end

local function spawnPack(land, mirror, gen: number)
	local rng = land.rng
	local packs = Floor5.PACKS[mirror.field]
	local comp = packs[rng:NextInteger(1, #packs)]
	local entries = {}
	for _, id in rollPack(rng, comp) do
		local a = rng:NextNumber(0, math.pi * 2)
		table.insert(entries, { id = id, pos = land.groundAt(mirror.pos + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(1, 5)) })
	end
	Remotes.CombatEvent:FireAllClients({ t = "burst", pos = mirror.pos + Vector3.new(0, 6, 0), r = 5, color = Color3.fromRGB(255, 120, 80), dur = 0.6 })
	local group = MonsterService.spawnMixed(entries, function()
		task.delay(Floor5.RESPAWN, function()
			if generation == gen then
				spawnPack(land, mirror, gen)
			end
		end)
	end, { nav = land.nav })
	release(land, group.members, mirror)
	if mirror.field == "HELLFIRE" and (milarodon == nil or milarodon.dead) and rng:NextNumber() < (Workspace:GetAttribute("MilarodonChance") or Floor5.MILARODON_CHANCE) then
		spawnMilarodon(land, mirror)
	end
end
Floor5Service.spawnPack = spawnPack

---------------------------------------------------------------- 필드 보스
local bosses = {} :: { [string]: any }

local function sixthOpen(): boolean
	local b = bosses.WRAITH
	return b ~= nil and b.rec ~= nil and b.rec.dead
end

local function setSixth(open: boolean)
	local land = Floor5Service.land
	local s = land and land.sixth
	if not s then
		return
	end
	if open == (s.gate ~= nil) then
		return
	end
	if not open then
		s.gate:Destroy()
		s.gate = nil
		return
	end
	local gate = PortalGate.before(s.slab, true)
	local pr = Floor5Service.prompt(gate, "들어가기", "6층 · 대해", 0.5)
	pr.Triggered:Connect(function(player)
		s.enter(player)
	end)
	DungeonRun.addWaitPrompt(gate)
	s.gate = gate
end

local function spawnBoss(land, field: string, gen: number)
	local b = land.boss[field]
	if not b then
		return
	end
	local id = if field == "HELLFIRE" then "Ifrit" else "SoulEater"
	local rec = MonsterService.spawn(id, land.groundAt(b.center), false)
	if not rec then
		return
	end
	rec.nav = false -- 넓은 원반 안: 곧장
	bosses[field] = { rec = rec, gen = gen }
	if field == "WRAITH" then
		setSixth(false)
	end
end

-- 보스가 쓰러지면: 소울이터는 6층 포탈을 연다. 일정 시간 뒤 다시 나타난다
table.insert(MonsterService.killListeners, function(rec)
	for field, b in bosses do
		if b.rec == rec then
			local gen = b.gen
			if field == "WRAITH" then
				setSixth(true)
				for _, p in Players:GetPlayers() do
					local r = rootOf(p)
					if r and Floor5.contains(r.Position) then
						Remotes.CombatEvent:FireClient(p, { t = "note", text = "6층 포탈이 열렸다" })
						Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.35, dur = 1.4 })
					end
				end
			end
			task.delay(Workspace:GetAttribute("Floor5BossRespawn") or Floor5.BOSS_RESPAWN, function()
				if generation == gen and Floor5Service.land then
					spawnBoss(Floor5Service.land, field, gen)
				end
			end)
		end
	end
end)

---------------------------------------------------------------- 밀라로든의 거울 → 히든 필드 불의 거울
local function dropMirror(at: Vector3)
	local land = Floor5Service.land
	if not land then
		return
	end
	local g = land.groundAt(at)
	local item = Instance.new("Part")
	item.Name = "MilarodonMirror"
	item.Anchored = true
	item.CanCollide = false
	item.Size = Vector3.new(2.6, 3.2, 0.3)
	item.CFrame = CFrame.new(g + Vector3.new(0, 1.8, 0)) * CFrame.Angles(-0.3, math.random() * 6, 0)
	item.Material = Enum.Material.Glass
	item.Reflectance = 0.6
	item.Color = Color3.fromRGB(255, 150, 110)
	item.CastShadow = false
	item.Parent = land.folder
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 130, 90)
	l.Range = 14
	l.Brightness = 1.2
	l.Shadows = false
	l.Parent = item
	local pr = prompt(item, "마력 흘려넣기", "밀라로든의 거울", 1.5)
	local used = false
	pr.Triggered:Connect(function(player)
		if used or not Floor5Service.mirror then
			return
		end
		used = true
		-- 곁에 있던 사람들이 함께 빨려 들어간다(원작: 거울에 마력을 넣으면 그 너머로)
		local group = {}
		for _, p in Players:GetPlayers() do
			local r = rootOf(p)
			if r and flat(r.Position, item.Position) <= 24 and DungeonRun.inRun(p) then
				table.insert(group, p)
			end
		end
		if #group == 0 then
			table.insert(group, player)
		end
		item:Destroy()
		Floor5Service.mirror.enter(group)
	end)
	task.delay(Floor5.MIRROR_ITEM_LIFE, function()
		if item.Parent then
			item:Destroy()
		end
	end)
	return item
end
Floor5Service.dropMirror = dropMirror

table.insert(MonsterService.killListeners, function(rec)
	if rec.id == "Milarodon" then
		if rec == milarodon then
			milarodon = nil
		end
		dropMirror(rec.root.Position)
	end
end)

---------------------------------------------------------------- 로프
local riding = {} :: { [Player]: boolean }

local function rideRope(player: Player, rope, fromA: boolean)
	local r = rootOf(player)
	local hum = humOf(player)
	if not r or not hum or riding[player] or hum.Health <= 0 then
		return
	end
	riding[player] = true
	local a, b = rope.hang[1], rope.hang[2]
	local land0, land1 = rope.a, rope.b
	if not fromA then
		a, b = b, a
		land0, land1 = land1, land0
	end
	local look = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Unit
	local ch = player.Character :: Model
	r.Anchored = true
	local dist = (b - a).Magnitude
	local dur = dist / 14
	local t0 = os.clock()
	while os.clock() - t0 < dur do
		local t = (os.clock() - t0) / dur
		if not ch.Parent or hum.Health <= 0 then
			break
		end
		local p = a:Lerp(b, t) - Vector3.new(0, math.sin(t * math.pi) * 1.2 + 2.6, 0) -- 밧줄에 매달려 건넌다
		ch:PivotTo(CFrame.lookAt(p, p + look))
		task.wait()
	end
	if ch.Parent then
		ch:PivotTo(CFrame.lookAt(land1, land1 + look))
	end
	r.Anchored = false
	riding[player] = nil
	local _ = land0
end

local function setupRopes(land)
	for _, rope in land.ropes do
		local prA = prompt(rope.postA, "로프 타기", "끊긴 길", 0.3)
		prA.Triggered:Connect(function(player)
			rideRope(player, rope, true)
		end)
		local prB = prompt(rope.postB, "로프 타기", "끊긴 길", 0.3)
		prB.Triggered:Connect(function(player)
			rideRope(player, rope, false)
		end)
	end
end

---------------------------------------------------------------- 스타트 포인트 포탈 비석 · 6층 포탈
local function stele(parent: Instance, at: Vector3, look: Vector3, color: Color3)
	local cf = CFrame.lookAt(at, at + look)
	local slab = Gen.part(parent, { Name = "Stele", Size = Vector3.new(7, 12, 1.6), CFrame = cf * CFrame.new(0, 6, 0), Color = Color3.fromRGB(46, 40, 42), Material = Enum.Material.Slate })
	local rune = Gen.part(parent, {
		Name = "Rune", Size = Vector3.new(4.6, 8, 0.2), CFrame = cf * CFrame.new(0, 6.4, -0.85), Color = color,
		Material = Enum.Material.Neon, Transparency = 0.9, CanCollide = false, CanQuery = false,
	})
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 26
	light.Brightness = 0
	light.Shadows = false
	light.Parent = rune
	return slab, rune, light
end

local function goSixth(player: Player)
	if not sixthOpen() then
		return
	end
	if Floor5Service.onSixthFloor and Floor5Service.onSixthFloor(player) then
		return
	end
	-- 6층이 없을 때: 판을 끝내고(손실 없음) 광장으로
	DungeonRun.finish(player, "leave")
	local ch = player.Character
	if ch then
		ch:PivotTo(plazaCFrame())
	end
	notify(player, "6층 「대해」 준비 중")
end

local function setupSteles(land)
	-- 스타트 포인트: 기다리기(던전이 끝날 때까지) 비석
	local away = Vector3.new(0, 0, -1)
	local camp, _, light = stele(land.decor, land.startPos + Vector3.new(0, 0, -20), -away, Color3.fromRGB(255, 90, 80))
	light.Brightness = 0.8
	DungeonRun.addWaitPrompt(camp)
	-- 망령의 협곡 가장 깊은 원반: 6층 포탈(소울이터를 잡아야 열린다)
	local b = land.boss.WRAITH
	if b then
		local dir = Vector3.new(b.center.X - Floor5.ORIGIN.X, 0, b.center.Z - Floor5.ORIGIN.Z).Unit
		local at = land.groundAt(b.center + dir * (b.r - 10))
		local slab, rune = stele(land.decor, at, -dir, Color3.fromRGB(120, 170, 255))
		rune:Destroy()
		PortalGate.slab(slab, b.center)
		DungeonRun.addWaitPrompt(slab)
		land.sixth = { slab = slab, enter = goSixth } -- 포탈은 소울이터가 죽으면 setSixth 가 연다
	end
end

---------------------------------------------------------------- 필드 효과 · 용암 · 땅울림
local state: { [Player]: any } = {}

-- [잿불낙인]·[지박령]: 지금 필드에 따라 전투 수치를 바꾼다(필드가 바뀔 때 다시 계산)
table.insert(CombatService.statOverrides, function(player: Player, s)
	local f = player:GetAttribute("Floor5Field")
	if f == "HELLFIRE" then
		local E = Floor5.EMBER_BRAND
		s.costMult = (s.costMult or 1) * E.costMult
		s.elemRes.fire = (s.elemRes.fire or 0) + E.fireRes
	elseif f == "WRAITH" then
		local B = Floor5.BOUND_SPIRIT
		s.physRes = (s.physRes or 0) + B.physRes
		s.elemRes.dark = (s.elemRes.dark or 0) + B.darkRes
	end
end)

local FIELD_NOTE = { HELLFIRE = "잿불낙인", WRAITH = "지박령" }

local lavaParams = RaycastParams.new()
lavaParams.FilterType = Enum.RaycastFilterType.Include

local function lavaUnder(r: BasePart): BasePart?
	local hit = Workspace:Raycast(r.Position, Vector3.new(0, -9, 0), lavaParams)
	if hit and hit.Instance:GetAttribute("Lava") then
		return hit.Instance :: BasePart
	end
	return nil
end

local function burnPlayer(player: Player, frac: number, at: Vector3)
	local hum = humOf(player)
	if hum and hum.Health > 0 and MonsterService.damagePlayer then
		MonsterService.damagePlayer(player, hum.MaxHealth * frac, at, { trap = true, element = "fire" })
	end
end

local function tickPlayers(dt: number, now: number)
	local land = Floor5Service.land
	for _, player in Players:GetPlayers() do
		local st = state[player]
		if not st then
			st = { field = nil, nextLava = 0 }
			state[player] = st
		end
		local r = rootOf(player)
		local mirrorIn = r ~= nil and Floor5.inMirror(r.Position)
		local field = nil
		if r and land and Floor5.contains(r.Position) then
			field = Floor5.fieldAt(r.Position)
		elseif mirrorIn then
			field = "MIRROR"
		end
		if field ~= st.field then
			local was = st.field
			st.field = field
			player:SetAttribute("Floor5Field", field)
			if field and DungeonRun.inRun(player) then
				player:SetAttribute("RunFloorName", if field == "MIRROR" then Floor5.NAME .. " · 불의 거울" else Floor5.NAME .. " · " .. Floor5.fieldName(field))
			end
			if FIELD_NOTE[field] then
				Remotes.CombatEvent:FireClient(player, { t = "note", text = FIELD_NOTE[field] })
			end
			if FIELD_NOTE[field] or FIELD_NOTE[was] then
				pcall(CombatService.refreshStats, player, false)
			end
		end
		-- 용암·낭떠러지(원작: 용암이 흘러 강한 열기를 내뿜는 낭떠러지)
		if r and field and field ~= "MIRROR" and now >= st.nextLava and not riding[player] then
			local lava = lavaUnder(r)
			if lava then
				st.nextLava = now + 0.5
				local ra, rb = lava:GetAttribute("ReturnA"), lava:GetAttribute("ReturnB")
				if ra and rb and r.Position.Y < Floor5.ORIGIN.Y - 4 then
					-- 끊긴 길에서 떨어졌다: 크게 데고 가까운 끝으로 기어오른다
					burnPlayer(player, Floor5.CHASM_DAMAGE, r.Position)
					local back = if (r.Position - ra).Magnitude < (r.Position - rb).Magnitude then ra else rb
					local ch = player.Character
					if ch then
						ch:PivotTo(CFrame.new(back) * r.CFrame.Rotation)
					end
				else
					burnPlayer(player, Floor5.LAVA_DAMAGE, r.Position)
				end
			end
		end
	end
	local _ = dt
end

-- 망령의 협곡 땅울림(원작: 몇 분 주기로 땅이 흔들린다) + 낙석(설계)
local function quake()
	local Q = Floor5.QUAKE
	for _, player in Players:GetPlayers() do
		local r = rootOf(player)
		if r and player:GetAttribute("Floor5Field") == "WRAITH" then
			Remotes.CombatEvent:FireClient(player, { t = "shake", power = 0.6, dur = 2.4 })
			local spots = { Vector3.new(r.Position.X, r.Position.Y - 2.5, r.Position.Z) }
			for _ = 2, Q.rocks do
				local a = math.random() * math.pi * 2
				local d = 4 + math.random() * 14
				table.insert(spots, r.Position + Vector3.new(math.cos(a) * d, -2.5, math.sin(a) * d))
			end
			for _, g in spots do
				Remotes.CombatEvent:FireClient(player, { t = "zone", pos = g + Vector3.new(0, 0.3, 0), r = Q.radius, color = Color3.fromRGB(150, 140, 130), hold = Q.warn, dur = 0.2 })
			end
			task.delay(Q.warn, function()
				local r2 = rootOf(player)
				for _, g in spots do
					Remotes.CombatEvent:FireClient(player, { t = "burst", pos = g + Vector3.new(0, 2, 0), r = Q.radius, color = Color3.fromRGB(110, 100, 96), dur = 0.5 })
				end
				if not r2 then
					return
				end
				for _, g in spots do
					if flat(g, r2.Position) <= Q.radius and math.abs(r2.Position.Y - g.Y) < 10 then
						local hum = humOf(player)
						if hum and MonsterService.damagePlayer then
							MonsterService.damagePlayer(player, hum.MaxHealth * Q.mult, g, { trap = true, knock = 4, stagger = 0.4 })
						end
						break
					end
				end
			end)
		end
	end
end
Floor5Service.quake = quake

---------------------------------------------------------------- 공개 함수
function Floor5Service.generate(seed: number?)
	generation += 1
	local gen = generation
	local s = seed or (os.time() + math.random(1, 100000))
	local t0 = os.clock()
	for _, b in bosses do
		if b.rec and not b.rec.dead then
			MonsterService.remove(b.rec)
		end
	end
	table.clear(bosses)
	local land = Gen.generate(s)
	Floor5Service.land = land
	lavaParams.FilterDescendantsInstances = { land.lavaFolder }
	setupRopes(land)
	setupSteles(land)
	for _, m in land.mirrors do
		spawnPack(land, m, gen)
	end
	spawnBoss(land, "HELLFIRE", gen)
	spawnBoss(land, "WRAITH", gen)
	local parts = 0
	for _, d in land.folder:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	print(string.format("[Floor5] 생성 완료 seed=%d, %.2f초, 거울 %d, 로프 %d, 부품 %d", s, os.clock() - t0, #land.mirrors, #land.ropes, parts))
	return land
end

-- 4층 10단계 5층 포탈로 들어왔을 때
function Floor5Service.enter(player: Player): boolean
	local land = Floor5Service.land
	if not land or not player.Character then
		return false
	end
	teleport(player, land.start)
	if not DungeonRun.inRun(player) then
		DungeonRun.start(player)
	end
	DungeonRun.setFloor(player, 5, nil)
	AchievementService.unlock(player, "floor5") -- 원작: 처음 5층에 온 사람은 영혼력 +20
	return true
end

function Floor5Service.start()
	Floor5Service.generate()
	task.spawn(function()
		local last = os.clock()
		local nextQuake = os.clock() + math.random(Floor5.QUAKE.every[1], Floor5.QUAKE.every[2])
		while true do
			task.wait(0.25)
			local now = os.clock()
			local dt = math.min(now - last, 1)
			last = now
			local ok, err = pcall(tickPlayers, dt, now)
			if not ok then
				warn("[Floor5] 필드 효과 오류:", err)
			end
			if now >= nextQuake then
				nextQuake = now + math.random(Floor5.QUAKE.every[1], Floor5.QUAKE.every[2])
				pcall(quake)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		state[player] = nil
		riding[player] = nil
	end)
end

return Floor5Service
