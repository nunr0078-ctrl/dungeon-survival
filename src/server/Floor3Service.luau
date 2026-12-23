-- 3층 순례자의 길 (원작 근거·설계 구분은 Config/Floor3.luau 머리말)
--   2층 지역마다 다른 도착 지점(녹빛꼬리 습지·강철바위 언덕·칠흑의 강어귀·황혼의 비탈길), 도착 지점엔 2층으로 돌아가는 포탈
--   한가운데 마녀의 숲: 방향치·환청·환각·통각강화, 마녀의 눈(한자리에 오래 있으면 카니바로), 마녀의 오두막(유일한 안전지대)
--   오크 군락지 제단: 대전사의 마석 7개를 바치면 석상에서 오크 히어로 셋이 깨어난다
--   숲 한가운데 4층 포탈 → 4층 천공의 탑(Floor4Service)
-- 플레이어 속성(클라이언트가 씀): Floor3Field(지금 필드) · Disoriented(방향치) · PainAmp(통각강화 배율) · WitchEye(0~1, 마녀의 눈 차오름)
--   · OrcStones(대전사의 마석)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Floor2 = require(ReplicatedStorage.Shared.Config.Floor2)
local Floor3 = require(ReplicatedStorage.Shared.Config.Floor3)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MonsterService = require(script.Parent.MonsterService)
local SpawnPool = require(script.Parent.SpawnPool)
local Floor3Generator = require(script.Parent.Floor3Generator)
local Floor2Service = require(script.Parent.Floor2Service)
local DungeonRun = require(script.Parent.DungeonRunService)

local Floor3Service = {}
Floor3Service.land = nil :: any
Floor3Service.onFourthFloor = nil :: ((Player) -> boolean)? -- 4층 천공의 탑(Floor4Service)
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

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function orb(name: string, pos: Vector3, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.Neon
	p.Color = Color3.new(color.R * 0.6, color.G * 0.6, color.B * 0.6) -- 12-23 번짐에 타지 않게 어둡게
	p.Anchored = true
	p.CanCollide = false
	p.Size = Vector3.new(6, 6, 6)
	p.Transparency = 0.15
	p.CFrame = CFrame.new(pos)
	p.Parent = parent
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 22
	light.Brightness = 0.7
	light.Parent = p
	return p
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

---------------------------------------------------------------- 포탈
-- 2층으로 돌아가기: 그 지역 3층 포탈 비석 앞으로
local function backToSecond(player: Player, dir: string)
	local region = Floor2Service.regions[dir]
	local ch = player.Character
	if not region or not ch then
		return
	end
	local s = region.steles[region.real]
	local stele = s and s.part
	if not stele then
		return
	end
	local at = stele.Position + stele.CFrame.LookVector * 10 - Vector3.new(0, 2, 0)
	ch:PivotTo(CFrame.lookAt(at, at + stele.CFrame.LookVector))
	DungeonRun.setFloor(player, 2, dir)
end

local function goFourth(player: Player)
	if Floor3Service.onFourthFloor and Floor3Service.onFourthFloor(player) then
		return
	end
	-- 4층이 없을 때: 판을 끝내고(손실 없음) 광장으로
	DungeonRun.finish(player, "leave")
	local ch = player.Character
	if ch then
		ch:PivotTo(plazaCFrame())
	end
	notify(player, "4층 「천공의 탑」 준비 중")
end

local function buildPortals(land)
	for dir, a in land.arrivals do
		local o = orb("ReturnPortal_" .. dir, a.pos + Vector3.new(0, 5, 0), Color3.fromRGB(226, 240, 214), land.folder)
		local pr = prompt(o, "들어가기", "2층 · " .. Floor2.REGIONS[dir].name, 0.5)
		pr.Triggered:Connect(function(player)
			backToSecond(player, dir)
		end)
		DungeonRun.addWaitPrompt(o)
	end
	local four = orb("FourthPortal", land.portalPos, Color3.fromRGB(196, 214, 255), land.folder)
	local pr = prompt(four, "들어가기", "4층 · 천공의 탑", 0)
	pr.Triggered:Connect(goFourth)
	DungeonRun.addWaitPrompt(four)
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

local function spawnPack(land, field: string, pos: Vector3, gen: number, pool, index: number)
	local sp = Floor3.SPAWNS[field]
	local rng = land.rng
	local comp = sp.packs[rng:NextInteger(1, #sp.packs)]
	-- 마녀의 숲: 드물게 드라이어드(원작: 굉장히 낮은 확률)
	if field == "WITCH" and rng:NextNumber() < Floor3.DRYAD_CHANCE then
		comp = { Dryad = { 1, 1 } }
	end
	local entries = {}
	for _, id in rollPack(rng, comp) do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(0, 6)
		table.insert(entries, { id = id, pos = land.groundAt(pos + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)) })
	end
	MonsterService.spawnMixed(entries, function()
		task.delay(Floor3.RESPAWN, function()
			if generation == gen then
				local p2, i2 = pool:move(index) -- 12-23 비어 있는 다른 자리에서
				spawnPack(land, field, p2, gen, pool, i2)
			end
		end)
	end, { noNav = true, bold = true })
end

local function populate(land, gen: number)
	for field, list in land.spots do
		local pool = SpawnPool.new(list)
		pool:fill(function(pos, i)
			spawnPack(land, field, pos, gen, pool, i)
		end)
	end
end

---------------------------------------------------------------- 오크 군락지 제단(원작: 대전사의 마석 → 석상 껍질이 벗겨지며 영웅 셋)
local HERO_IDS = { "OrcHeroDanish", "OrcHeroBelta", "OrcHeroTargus" }

local function setStatue(land, intact: boolean)
	for _, p in land.altar.statue do
		TweenService:Create(p, TweenInfo.new(if intact then 2 else 0.6), { Transparency = if intact then 0 else 1 }):Play()
		p.CanCollide = intact
	end
end

local function awakenHeroes(land, player: Player)
	local alt = land.altar
	alt.awake = true
	local gen = generation
	for _, p in alt.statue do
		Remotes.CombatEvent:FireAllClients({ t = "burst", pos = p.Position, r = 2.5, color = Color3.fromRGB(130, 124, 116), dur = 0.6 })
	end
	setStatue(land, false)
	for _, pl in Players:GetPlayers() do
		local r = rootOf(pl)
		if r and flat(r.Position, alt.part.Position) < 120 then
			Remotes.CombatEvent:FireClient(pl, { t = "shake", power = 0.4, dur = 1.6 })
		end
	end
	local heroes = {}
	for i, id in HERO_IDS do
		local rec = MonsterService.spawn(id, alt.heroSpots[i], false)
		if rec then
			rec.target = player
			table.insert(heroes, rec)
		end
	end
	task.spawn(function()
		while generation == gen do
			task.wait(2)
			local alive = false
			for _, h in heroes do
				if not h.dead then
					alive = true
				end
			end
			if not alive then
				break
			end
		end
		task.wait(Floor3.ALTAR.reform)
		if generation == gen then
			alt.awake = false
			setStatue(land, true)
		end
	end)
end

local function setupAltar(land)
	local alt = land.altar
	local pr = prompt(alt.part, "바치기", string.format("오크 대전사의 마석 %d개", Floor3.ALTAR.stones), 1.2)
	alt.prompt = pr
	pr.Triggered:Connect(function(player)
		if land ~= Floor3Service.land or alt.awake then
			return
		end
		local have = player:GetAttribute("OrcStones") or 0
		if have < Floor3.ALTAR.stones then
			notify(player, string.format("대전사의 마석 %d / %d", have, Floor3.ALTAR.stones), "warn")
			return
		end
		player:SetAttribute("OrcStones", have - Floor3.ALTAR.stones)
		awakenHeroes(land, player)
	end)
end

-- 오크 대전사를 잡으면 가장 많이 때린 사람에게 대전사의 마석 1개(그 판 동안만)
table.insert(MonsterService.killListeners, function(rec, _damagers, top)
	if rec.id == "OrcGreatWarrior" and top and DungeonRun.inRun(top) then
		local n = (top:GetAttribute("OrcStones") or 0) + 1
		top:SetAttribute("OrcStones", n)
		Remotes.CombatEvent:FireClient(top, { t = "note", text = string.format("대전사의 마석 %d / %d", n, Floor3.ALTAR.stones) })
	end
end)

---------------------------------------------------------------- 마녀의 오두막(원작: 숲 유일한 안전지대, 무작위 자리에 생겨 일정 시간 유지)
local function buildHut(at: Vector3, parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "WitchHut"
	local wood = Color3.fromRGB(86, 66, 50)
	local function p(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, collide: boolean?)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.Size = size
		part.CFrame = cf
		part.Color = color
		part.Material = mat or Enum.Material.Wood
		part.CanCollide = collide ~= false
		part.Parent = model
		return part
	end
	local base = CFrame.new(at)
	p("Floor", Vector3.new(16, 0.6, 14), base * CFrame.new(0, 0.3, 0), Color3.fromRGB(70, 54, 42))
	p("WallBack", Vector3.new(16, 8, 0.8), base * CFrame.new(0, 4, 7), wood)
	p("WallL", Vector3.new(0.8, 8, 14), base * CFrame.new(-8, 4, 0), wood)
	p("WallR", Vector3.new(0.8, 8, 14), base * CFrame.new(8, 4, 0), wood)
	p("WallFrontL", Vector3.new(5.5, 8, 0.8), base * CFrame.new(-5.25, 4, -7), wood)
	p("WallFrontR", Vector3.new(5.5, 8, 0.8), base * CFrame.new(5.25, 4, -7), wood)
	p("Lintel", Vector3.new(5, 2, 0.8), base * CFrame.new(0, 7, -7), wood)
	p("RoofL", Vector3.new(9.5, 0.8, 16), base * CFrame.new(-4.2, 10, 0) * CFrame.Angles(0, 0, 0.55), Color3.fromRGB(58, 44, 36))
	p("RoofR", Vector3.new(9.5, 0.8, 16), base * CFrame.new(4.2, 10, 0) * CFrame.Angles(0, 0, -0.55), Color3.fromRGB(58, 44, 36))
	p("Bed", Vector3.new(4, 1.2, 7), base * CFrame.new(-5, 1.2, 3), Color3.fromRGB(110, 92, 70), Enum.Material.Fabric)
	local hearth = p("Hearth", Vector3.new(2, 1, 2), base * CFrame.new(5, 1, 4), Color3.fromRGB(255, 140, 60), Enum.Material.Neon, false)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 170, 100)
	light.Range = 18
	light.Brightness = 1.4
	light.Parent = hearth
	-- 보랏빛 껍질 나무(설계 표식): 멀리서도 오두막을 알아보게
	p("PurpleTrunk", Vector3.new(16, 2.2, 2.2), base * CFrame.new(11, 8, 9) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(120, 70, 150))
	local crown = p("PurpleCrown", Vector3.new(12, 9, 12), base * CFrame.new(11, 17, 9), Color3.fromRGB(110, 70, 140), Enum.Material.Grass, false)
	crown.Shape = Enum.PartType.Ball
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(190, 140, 255)
	glow.Range = 30
	glow.Brightness = 1
	glow.Parent = crown
	model.Parent = parent
	return model
end

local function hutCycle(land, gen: number)
	local W = Floor3.WITCH
	task.spawn(function()
		while generation == gen do
			local site = land.hutSites[land.rng:NextInteger(1, #land.hutSites)]
			local hut = buildHut(site, land.folder)
			land.hut = { pos = site, model = hut }
			task.wait(W.hutLife)
			if generation ~= gen then
				break
			end
			land.hut = nil
			hut:Destroy()
			task.wait(W.hutGap)
		end
	end)
end

local function inHut(pos: Vector3): boolean
	local land = Floor3Service.land
	local hut = land and land.hut
	return hut ~= nil and flat(pos, hut.pos) <= Floor3.WITCH.hutSafeR and math.abs(pos.Y - hut.pos.Y) < 14
end
table.insert(MonsterService.safeChecks, inHut)

---------------------------------------------------------------- 마녀의 숲: 필드 효과·마녀의 눈·움직이는 나무
local state: { [Player]: any } = {}

local function clearEffects(player: Player)
	for _, k in { "Disoriented", "PainAmp", "WitchEye" } do
		player:SetAttribute(k, nil)
	end
end

-- 마녀의 눈(원작): 한자리에 오래 머물면 카니바로. 숲에 오래 있을수록 그 시간이 짧아진다(12-03: 2분 → 최소 40초)
local function eyeLimit(st): number
	local W = Floor3.WITCH
	local test = Workspace:GetAttribute("EyeLimit") -- 스튜디오 테스트용 덮어쓰기(/eye 초)
	if type(test) == "number" then
		return test
	end
	return math.max(W.eyeMin, W.eyeStart - W.eyeShrink * (st.forestTime / 60))
end

local function summonCarnivaro(land, player: Player, root: BasePart)
	-- 안개 너머 뒤쪽에서 나타난다
	local back = -Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if back.Magnitude < 0.1 then
		back = Vector3.new(1, 0, 0)
	end
	local a = math.atan2(back.Z, back.X) + (math.random() - 0.5) * 1.2
	local at = root.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * Floor3.WITCH.carnivaroDist
	local rec = MonsterService.spawn("Carnivaro", land.groundAt(at), false)
	if rec then
		rec.prey = player
		rec.target = player
	end
	return rec
end

local function tickPlayers(dt: number)
	local land = Floor3Service.land
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		local st = state[player]
		if not st then
			st = { field = nil, forestTime = 0, still = 0, anchor = nil, carnivaro = nil }
			state[player] = st
		end
		local field = nil
		local inside = root ~= nil and land ~= nil and Floor3.contains(root.Position)
		if inside then
			field = Floor3.fieldAt((root :: BasePart).Position)
		end
		-- 지금 필드 이름(진행 띠)
		local fieldKey = if inside then (field or "ROAD") else nil
		if fieldKey ~= st.field then
			st.field = fieldKey
			player:SetAttribute("Floor3Field", fieldKey)
			if inside and DungeonRun.inRun(player) then
				player:SetAttribute("RunFloorName", Floor3.NAME .. " · " .. Floor3.fieldName(field))
			end
		end
		-- 사냥감이 층을 떠나면 카니바로는 사라진다
		if st.carnivaro and (st.carnivaro.dead or not inside) then
			if not st.carnivaro.dead then
				for _, s in st.carnivaro.summons or {} do
					MonsterService.remove(s)
				end
				MonsterService.remove(st.carnivaro)
			end
			st.carnivaro = nil
		end
		local inWitch = inside and field == "WITCH" and not inHut((root :: BasePart).Position)
		if not inWitch then
			if player:GetAttribute("Disoriented") then
				clearEffects(player)
			end
			if not (inside and field == "WITCH") then -- 오두막 안은 숲에 있는 시간을 이어 간다
				st.forestTime = 0
			end
			st.still, st.anchor = 0, nil
			continue
		end
		-- 숲에 들어서면: 방향치·환청·환각(클라이언트)·통각강화(받는 피해)
		local r = root :: BasePart
		player:SetAttribute("Disoriented", true)
		player:SetAttribute("PainAmp", Floor3.WITCH.painAmp)
		st.forestTime += dt
		if not st.anchor or flat(r.Position, st.anchor) > Floor3.WITCH.eyeMoveR then
			st.anchor = r.Position
			st.still = 0
		else
			st.still += dt
		end
		local limit = eyeLimit(st)
		player:SetAttribute("WitchEye", math.clamp(st.still / limit, 0, 1))
		if st.still >= limit and not st.carnivaro and DungeonRun.inRun(player) then
			st.still = 0
			st.carnivaro = summonCarnivaro(land, player, r)
		end
	end
end

-- 움직이는 나무(원작): 숲에 사람이 있으면 근처 나무 몇 그루가 안 보는 사이 자리를 옮긴다
local function moveTrees(land)
	local nearPlayers = {}
	for _, player in Players:GetPlayers() do
		local r = rootOf(player)
		if r and Floor3.fieldAt(r.Position) == "WITCH" and Floor3.contains(r.Position) then
			table.insert(nearPlayers, r.Position)
		end
	end
	if #nearPlayers == 0 then
		return
	end
	local moved = 0
	for _ = 1, 40 do
		if moved >= Floor3.WITCH.movingCount then
			break
		end
		local tree = land.trees[land.rng:NextInteger(1, #land.trees)]
		if tree.Parent and tree.PrimaryPart then
			local pos = tree.PrimaryPart.Position
			local ok = false
			for _, p in nearPlayers do
				local d = flat(pos, p)
				if d > 24 and d < 90 then
					ok = true
				elseif d <= 24 then
					ok = false
					break
				end
			end
			if ok then
				local a = land.rng:NextNumber(0, math.pi * 2)
				local off = Vector3.new(math.cos(a), 0, math.sin(a)) * land.rng:NextNumber(6, 11)
				local goal = land.groundAt(pos + off)
				local delta = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z)
				local cv = Instance.new("CFrameValue")
				cv.Value = tree:GetPivot()
				local target = cv.Value + delta
				cv.Changed:Connect(function(v)
					if tree.Parent then
						tree:PivotTo(v)
					end
				end)
				local tw = TweenService:Create(cv, TweenInfo.new(4, Enum.EasingStyle.Sine), { Value = target })
				tw.Completed:Once(function()
					cv:Destroy()
				end)
				tw:Play()
				moved += 1
			end
		end
	end
end

---------------------------------------------------------------- 공개 함수
function Floor3Service.generate(seed: number?)
	generation += 1
	local gen = generation
	local s = seed or (os.time() + math.random(1, 100000))
	local t0 = os.clock()
	local land = Floor3Generator.generate(s)
	Floor3Service.land = land
	buildPortals(land)
	setupAltar(land)
	populate(land, gen)
	hutCycle(land, gen)
	local n = 0
	for _, list in land.spots do
		n += #list
	end
	print(string.format("[Floor3] 생성 완료 seed=%d, %.2f초, 무리 자리 %d, 숲 나무 %d", s, os.clock() - t0, n, #land.trees))
	return land
end

-- 2층 지역 dir(N·E·S·W)의 3층 포탈로 들어왔을 때
function Floor3Service.enter(player: Player, dir: string): boolean
	local land = Floor3Service.land
	local ch = player.Character
	local a = land and land.arrivals[dir]
	if not a or not ch then
		return false
	end
	ch:PivotTo(a.start)
	-- 카메라를 맵 안쪽(갈 방향) 뒤로: 예전 카메라 방향이 남으면 캐릭터가 그쪽을 보며 돌아가는 포탈 구슬을 정면으로 비춘다
	Remotes.RunEvent:FireClient(player, { t = "face", look = a.start.LookVector })
	if not DungeonRun.inRun(player) then
		DungeonRun.start(player)
	end
	DungeonRun.setFloor(player, 3, nil)
	return true
end

function Floor3Service.start()
	Floor2Service.onThirdFloor = function(player: Player, dir: string): boolean
		return Floor3Service.enter(player, dir)
	end
	Floor3Service.generate()
	task.spawn(function()
		local last = os.clock()
		local nextMove = 0
		while true do
			task.wait(0.25)
			local now = os.clock()
			local dt = math.min(now - last, 1)
			last = now
			local ok, err = pcall(tickPlayers, dt)
			if not ok then
				warn("[Floor3] 필드 효과 오류:", err)
			end
			local land = Floor3Service.land
			if land and now >= nextMove then
				nextMove = now + Floor3.WITCH.movingEvery
				pcall(moveTrees, land)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		local st = state[player]
		if st and st.carnivaro and not st.carnivaro.dead then
			MonsterService.remove(st.carnivaro)
		end
		state[player] = nil
	end)
end

return Floor3Service
