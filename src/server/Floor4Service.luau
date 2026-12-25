-- 4층 천공의 탑 (원작 근거·설계 구분은 Config/Floor4.luau 머리말)
--   탑 한 채 = 한 무리. 처음 들어온 사람이 탑을 열고, 5분 안에 들어온 사람은 같은 탑에 합류한다(원작: 5분 뒤 아무도 못 들어옴)
--   단계마다 석실 하나: 시련(용기 = 몬스터 / 인내 = 30초 버티기 / 지혜 = 함정 미로로 3단계 / 운명 = 무작위·함정)을 넘기면
--   문 셋이 열리고, 고른 문의 계단으로 위 단계에 오른다. 10단계엔 트롤과 5층 포탈 비석
--   세 문이 모두 운명이면 특수 단계 → 히든 필드 3종(Floor4Hidden)
-- 플레이어 속성(클라이언트가 씀): Floor4Zone(조명·공기: ROOM·SHAFT·PALE·TOP 석실 모습 / HEAT·COLD·GRIEF·WISDOM·LOCKED / 히든 키) · TowerSlot
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor4 = require(ReplicatedStorage.Shared.Config.Floor4)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MonsterService = require(script.Parent.MonsterService)
local EssenceService = require(script.Parent.EssenceService)
local PlayerData = require(script.Parent.PlayerData)
local Gen = require(script.Parent.Floor4Generator)
local K = require(script.Parent.Floor4Kit)
local SteerNav = require(script.Parent.SteerNav)
local DungeonRun = require(script.Parent.DungeonRunService)
local PortalGate = require(script.Parent.PortalGate)

local Floor4Service = {}
Floor4Service.towers = {} :: { [number]: any }
Floor4Service.hidden = nil :: any -- Floor4Hidden: enter(tower, key) — 히든 필드
Floor4Service.onFifthFloor = nil :: ((Player) -> boolean)? -- 5층 대마경(Floor5Service)
local towers = Floor4Service.towers

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function plazaCFrame(): CFrame
	local spawn = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	return if spawn then spawn.CFrame + Vector3.new(0, 4, 0) else CFrame.new(0, 6, 0)
end

local function charOf(player: Player): (Model?, Humanoid?, BasePart?)
	local ch = player.Character
	if not ch then
		return nil, nil, nil
	end
	return ch, ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function fxAll(e)
	Remotes.CombatEvent:FireAllClients(e)
end

---------------------------------------------------------------- 무리(탑)의 사람들
local function memberList(tower): { Player }
	local list = {}
	for p in tower.members do
		if p.Parent then
			table.insert(list, p)
		end
	end
	return list
end
Floor4Service.memberList = memberList

local function stageName(tower): string
	if tower.hiddenKey then
		return Floor4.NAME .. " · " .. Floor4.HIDDEN_NAME[tower.hiddenKey]
	end
	return string.format("%s · %d단계", Floor4.NAME, tower.stage)
end

local function setZone(tower, zone: string)
	tower.zone = zone
	for _, p in memberList(tower) do
		p:SetAttribute("Floor4Zone", zone)
	end
end
Floor4Service.setZone = setZone

local function refreshName(tower)
	for _, p in memberList(tower) do
		if DungeonRun.inRun(p) then
			p:SetAttribute("RunFloorName", stageName(tower))
		end
	end
end
Floor4Service.refreshName = refreshName

-- 지금 자리(석실·미로·밀실·히든 필드)로 모두 옮긴다. 조금씩 옆으로 벌려 세운다
local function moveAll(tower, cf: CFrame)
	local list = memberList(tower)
	for i, p in list do
		local ch = charOf(p)
		if ch then
			local off = (i - (#list + 1) / 2) * 3.5
			ch:PivotTo(cf * CFrame.new(off, 0, 0))
			Remotes.RunEvent:FireClient(p, { t = "face", look = cf.LookVector })
			Remotes.CombatEvent:FireClient(p, { t = "fade", dur = 0.6 })
		end
	end
end
Floor4Service.moveAll = moveAll

-- 화면을 잠깐 덮었다 걷음(석실이 다른 모습으로 바뀔 때)
local function blinkAll(tower)
	for _, p in memberList(tower) do
		Remotes.CombatEvent:FireClient(p, { t = "fade", dur = 0.9 })
	end
end

local function shakeAll(tower, power: number, dur: number)
	for _, p in memberList(tower) do
		Remotes.CombatEvent:FireClient(p, { t = "shake", power = power, dur = dur })
	end
end

local function track(tower, rec)
	if rec then
		table.insert(tower.monsters, rec)
	end
	return rec
end
Floor4Service.track = track

local function clearMonsters(tower)
	for _, rec in tower.monsters do
		for _, s in rec.summons or {} do -- 바포메트·정원지기가 부른 것까지
			if not s.dead then
				MonsterService.remove(s)
			end
		end
		if not rec.dead then
			MonsterService.remove(rec)
		end
	end
	table.clear(tower.monsters)
end
Floor4Service.clearMonsters = clearMonsters

-- 지난 자리는 모두 떠난 뒤 치운다
local function retire(tower, area)
	if area and area.model then
		task.delay(2, function()
			if area.model.Parent then
				area.model:Destroy()
			end
		end)
	end
end
Floor4Service.retire = retire

local function setArea(tower, area)
	local old = tower.area
	tower.area = area
	if old and old ~= area then
		retire(tower, old)
	end
	moveAll(tower, area.arrive)
end
Floor4Service.setArea = setArea

---------------------------------------------------------------- 보상 상자(인내의 시련 · 운명의 5등급)
local LOW_ESSENCES: { string } = {}
for id, e in Essences.list do
	if e.grade >= Floor4.ENDURANCE.chest.essenceMinGrade and not e.guardian then
		table.insert(LOW_ESSENCES, id)
	end
end
table.sort(LOW_ESSENCES)

local function chestReward(tower, player: Player, at: Vector3)
	local C = Floor4.ENDURANCE.chest
	local amount = tower.rng:NextInteger(C.manastone[1], C.manastone[2]) + math.floor(tower.stage * C.perStage)
	PlayerData.update(player, function(d)
		Manastones.add(d, C.stoneGrade, amount)
	end)
	notify(player, Manastones.name(C.stoneGrade) .. " +" .. amount, "reward")
	if #LOW_ESSENCES > 0 and tower.rng:NextNumber() < C.essenceChance then
		local id = LOW_ESSENCES[tower.rng:NextInteger(1, #LOW_ESSENCES)]
		local e = Essences.list[id]
		EssenceService.spawnOrb(id, tower.rng:NextInteger(1, #e.colors), at + Vector3.new(0, 1, -3))
	end
end

local function spawnChest(tower, title: string, onOpened: (() -> ())?)
	local room = tower.room
	local at = room.center
	local model, pr = Gen.chest(room.model, at, title, room.arrive.Position - at)
	local claimed = {}
	fxAll({ t = "burst", pos = at + Vector3.new(0, 1.5, 0), r = 3, color = Color3.fromRGB(255, 220, 150), dur = 0.6 })
	pr.Triggered:Connect(function(player)
		if not tower.members[player] or claimed[player] then
			return
		end
		claimed[player] = true -- 무리 한 사람마다 한 번씩
		chestReward(tower, player, at)
		local all = true
		for _, p in memberList(tower) do
			if not claimed[p] then
				all = false
			end
		end
		Gen.openChest(model)
		if all then
			pr.Enabled = false
		end
		if onOpened then
			onOpened()
			onOpened = nil
		end
	end)
	return model
end

---------------------------------------------------------------- 문 열기(시련을 넘긴 뒤)
local CHOICE_DOORS = { "N", "E", "W" }
local KINDS = { "COURAGE", "WISDOM", "ENDURANCE" }

local function rollDoors(tower)
	local special = tower.forceSpecial or tower.rng:NextNumber() < Floor4.SPECIAL_CHANCE
	tower.forceSpecial = false
	tower.special = special
	local forced = tower.forceDoor -- 개발 명령으로 정한 문(한 번만)
	tower.forceDoor = nil
	for _, key in CHOICE_DOORS do
		local kind
		if special then
			kind = "FATE"
		elseif forced then
			kind = forced
		elseif tower.rng:NextNumber() < Floor4.FATE_CHANCE then
			kind = "FATE"
		else
			kind = KINDS[tower.rng:NextInteger(1, #KINDS)]
		end
		Gen.setDoor(tower.room.doors[key], kind)
	end
end

local trialDone -- 아래에서 정의

local function openDoors(tower)
	local token = tower.token
	task.delay(Floor4.COURAGE.pause, function()
		if tower.token ~= token or tower.dead then
			return
		end
		tower.phase = "choose"
		if tower.forceDoor or tower.forceSpecial then -- 개발 명령: 이미 새겨진 문양을 바꿔 끼움
			rollDoors(tower)
		end
		shakeAll(tower, 0.25, 1.9)
		for _, key in CHOICE_DOORS do
			Gen.openDoor(tower.room.doors[key])
		end
	end)
end

---------------------------------------------------------------- 시련: 용기(몬스터가 쏟아진다)
local POOL_IDS, POOL_TOTAL = {}, 0
for id, w in Floor4.POOL do
	if Monsters.list[id] then
		table.insert(POOL_IDS, { id = id, w = w })
		POOL_TOTAL += w
	end
end
table.sort(POOL_IDS, function(a, b)
	return a.id < b.id
end)

local function pickPool(rng: Random, maxGrade: number?): string
	for _ = 1, 20 do
		local roll = rng:NextNumber() * POOL_TOTAL
		for _, e in POOL_IDS do
			roll -= e.w
			if roll <= 0 then
				if not maxGrade or (Monsters.list[e.id].grade or 9) >= maxGrade then
					return e.id
				end
				break
			end
		end
	end
	return "Lizardman"
end

local function spawnWave(tower, ids: { string }, positions: { Vector3 }, onWiped: () -> (), eliteChance: number?)
	local entries = {}
	for i, id in ids do
		local pos = positions[(i - 1) % #positions + 1]
		table.insert(entries, { id = id, pos = pos })
		fxAll({ t = "burst", pos = pos, r = 2.4, color = Color3.fromRGB(40, 30, 60), dur = 0.5 })
	end
	local group = MonsterService.spawnMixed(entries, onWiped, { nav = tower.room and tower.room.nav, noNav = true, bold = true, eliteChance = eliteChance }) -- 기둥 · 비석은 돌아가고 나머지는 곧장
	local list = memberList(tower)
	for _, rec in group.members do
		track(tower, rec)
		if #list > 0 then
			rec.target = list[tower.rng:NextInteger(1, #list)] -- 쏟아져 나오자마자 덤빈다
		end
	end
	return group
end
Floor4Service.spawnWave = spawnWave

local function courage(tower)
	local C = Floor4.COURAGE
	local rng = tower.rng
	local count = math.min(C.max, C.base + tower.stage * C.perStage)
	local ids = {}
	for _ = 1, count do
		table.insert(ids, pickPool(rng))
	end
	-- 드물게 6등급(청갑 거신병), 극악 확률로 5등급(트롤)
	if rng:NextNumber() < C.rare6 + tower.stage * C.rare6PerStage then
		ids[1] = Floor4.RARE6
	end
	if rng:NextNumber() < C.rare5 then
		table.insert(ids, Floor4.RARE5)
	end
	local ring = table.clone(tower.room.spawnRing)
	for i = #ring, 2, -1 do
		local j = rng:NextInteger(1, i)
		ring[i], ring[j] = ring[j], ring[i]
	end
	local token = tower.token
	spawnWave(tower, ids, ring, function()
		if tower.token == token then
			trialDone(tower)
		end
	end, Monsters.ELITE.groupChance + tower.stage * C.eliteBonus)
	shakeAll(tower, 0.3, 0.8)
end

---------------------------------------------------------------- 시련: 인내(30초 버티기)
local ENDURE_KINDS = { "HEAT", "COLD", "GRIEF" }

local function inRoom(tower, root: BasePart): boolean
	local c = tower.room.center
	return flat(root.Position, c) < Floor4.ROOM * 0.75 and math.abs(root.Position.Y - c.Y) < 20
end

local function hurt(player: Player, frac: number, at: Vector3, element: string?)
	local _, hum = charOf(player)
	if hum and hum.Health > 0 and MonsterService.damagePlayer then
		MonsterService.damagePlayer(player, hum.MaxHealth * frac, at, { trap = true, element = element })
	end
end

local function endurance(tower, kind: string?)
	local E = Floor4.ENDURANCE
	local rng = tower.rng
	kind = kind or ENDURE_KINDS[rng:NextInteger(1, #ENDURE_KINDS)]
	tower.endureKind = kind
	setZone(tower, kind :: string)
	local room = tower.room
	if not room.theme then
		Gen.theme(room, kind, rng)
	end
	local time = Workspace:GetAttribute("DevTrial") or E.time -- DevTrial: 스튜디오에서 오래 둘러볼 때
	local glass = Gen.hourglass(room.model, room.center, time)
	local around = SteerNav.new({ { room.center, 5 } }) -- 모래시계를 돌아서
	local token = tower.token
	local shades = {}
	task.spawn(function()
		local t0 = os.clock()
		local nextHazard, nextShade, nextTick = t0 + 2, t0 + 1, t0
		while tower.token == token and not tower.dead do
			local now = os.clock()
			local f = (now - t0) / time
			if f >= 1 then
				break
			end
			local list = {}
			for _, p in memberList(tower) do
				local _, hum, root = charOf(p)
				if hum and root and hum.Health > 0 and inRoom(tower, root) then
					table.insert(list, { p = p, root = root })
				end
			end
			if now >= nextTick then
				nextTick = now + 0.5
				for _, m in list do
					if kind == "HEAT" then
						hurt(m.p, E.heat.dps * 0.5, m.root.Position, "fire")
					elseif kind == "COLD" then
						hurt(m.p, E.cold.dps * 0.5, m.root.Position, "frost")
						if MonsterService.statusPlayer then
							MonsterService.statusPlayer(m.p, { slow = { mult = E.cold.slow, dur = 0.8 } })
						end
					end
				end
			end
			-- 더위: 바닥 틈에서 불길 / 추위: 얼음 가시 — 발밑에 미리 표시
			if (kind == "HEAT" or kind == "COLD") and now >= nextHazard and #list > 0 then
				local every = if kind == "HEAT" then E.heat.ventEvery else E.cold.spikeEvery
				local radius = if kind == "HEAT" then E.heat.ventRadius else E.cold.spikeRadius
				local mult = if kind == "HEAT" then E.heat.ventMult else E.cold.spikeMult
				nextHazard = now + every
				local m = list[rng:NextInteger(1, #list)]
				local a = rng:NextNumber(0, math.pi * 2)
				local at = Vector3.new(m.root.Position.X, room.center.Y, m.root.Position.Z) + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(0, 5)
				local color = if kind == "HEAT" then Color3.fromRGB(255, 120, 50) else Color3.fromRGB(170, 220, 255)
				fxAll({ t = "zone", pos = at + Vector3.new(0, 2.4, 0), r = radius, color = color, hold = 1.0, dur = 0.3 })
				task.delay(1.0, function()
					if tower.token ~= token then
						return
					end
					fxAll({ t = "f4burst", kind = kind, pos = at, r = radius }) -- 불기둥 · 얼음 결정(client/Floor4Fx)
					for _, p in memberList(tower) do
						local _, _, r = charOf(p)
						if r and flat(r.Position, at) <= radius and math.abs(r.Position.Y - at.Y) < 8 then
							hurt(p, mult, at, if kind == "HEAT" then "fire" else "frost")
							if kind == "COLD" and MonsterService.statusPlayer then
								MonsterService.statusPlayer(p, { root = 0.6 })
							end
						end
					end
				end)
			end
			-- 슬픔: 과거에 상처 준 사람들 — 얼굴 없는 그림자가 다가온다
			if kind == "GRIEF" and now >= nextShade and #list > 0 then
				nextShade = now + E.grief.every
				local alive = 0
				for _, s in shades do
					if not s.dead then
						alive += 1
					end
				end
				for _ = 1, math.min(E.grief.count, E.grief.max - alive) do
					local m = list[rng:NextInteger(1, #list)]
					local a = rng:NextNumber(0, math.pi * 2)
					local at = room.center + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(14, 42) + Vector3.new(0, 3, 0)
					local rec = track(tower, MonsterService.spawn("MemoryShade", at, false))
					if rec then
						rec.target, rec.nav = m.p, around
						table.insert(shades, rec)
						fxAll({ t = "burst", pos = at, r = 2, color = Color3.fromRGB(20, 18, 26), dur = 0.6 })
					end
				end
			end
			task.wait(0.1)
		end
		if tower.token ~= token or tower.dead then
			return
		end
		for _, s in shades do
			if not s.dead then
				fxAll({ t = "burst", pos = s.root.Position, r = 2, color = Color3.fromRGB(60, 56, 70), dur = 0.5 })
				MonsterService.remove(s)
			end
		end
		-- 환각이 걷히고 석실이 제 모습으로
		blinkAll(tower)
		setZone(tower, room.look)
		glass:Destroy()
		Gen.untheme(room)
		spawnChest(tower, "인내의 상자")
		trialDone(tower)
	end)
end

---------------------------------------------------------------- 운명의 5등급 / 5층 포탈 단계
local function rare5(tower)
	local token = tower.token
	local at = tower.room.center + Vector3.new(0, 3, -Floor4.ROOM / 2 + 18)
	shakeAll(tower, 0.5, 1.6)
	local group = spawnWave(tower, { Floor4.RARE5 }, { at }, function()
		if tower.token == token then
			spawnChest(tower, "운명의 상자")
			trialDone(tower)
		end
	end, 0)
	local _ = group
end

local function goFifth(player: Player)
	if Floor4Service.onFifthFloor and Floor4Service.onFifthFloor(player) then
		return
	end
	-- 5층이 없을 때: 판을 끝내고(손실 없음) 광장으로
	DungeonRun.finish(player, "leave")
	local ch = player.Character
	if ch then
		ch:PivotTo(plazaCFrame())
	end
	notify(player, "5층 「대마경」 준비 중")
end

local function portalStage(tower)
	local room = tower.room
	local slab = Gen.stele(room.shell, room.center, room.arrive.Position)
	DungeonRun.addWaitPrompt(slab)
	local function openFifth()
		Gen.wakeStele(slab)
		local gate = PortalGate.before(slab, true)
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText = "들어가기"
		pr.ObjectText = "5층 · 대마경"
		pr.HoldDuration = 0.5
		pr.MaxActivationDistance = 10
		pr.RequiresLineOfSight = false
		pr.Parent = gate
		pr.Triggered:Connect(function(player)
			if tower.members[player] then
				goFifth(player)
			end
		end)
		DungeonRun.addWaitPrompt(gate)
	end
	-- 원작: 5층 포탈이 있는 단계엔 무조건 5등급이 나온다
	--   트롤은 북쪽 쇠창살 뒤에 갇혀 있다가 창살을 벌리고 나온다
	local token = tower.token
	task.delay(2.2, function()
		if tower.token ~= token or tower.dead then
			return
		end
		shakeAll(tower, 0.35, 0.5)
		task.wait(0.9)
		if tower.token ~= token or tower.dead then
			return
		end
		local at = Gen.burstGate(room)
		shakeAll(tower, 0.7, 1.8)
		fxAll({ t = "burst", pos = at + Vector3.new(0, 5, 0), r = 9, color = Color3.fromRGB(150, 146, 140), dur = 0.7 })
		spawnWave(tower, { Floor4.RARE5 }, { at }, function()
			if tower.token ~= token then
				return
			end
			tower.phase = "portal"
			openFifth()
			shakeAll(tower, 0.3, 1.2)
		end, 0)
	end)
end

---------------------------------------------------------------- 단계 이동
local startTrial -- 아래에서 정의

local function connectDoors(tower, room)
	for _, key in CHOICE_DOORS do
		local door = room.doors[key]
		if not door then -- 꼭대기 홀에는 문이 없다(비석뿐)
			continue
		end
		door.prompt.Triggered:Connect(function(player)
			if tower.dead or not tower.members[player] or tower.room ~= room or not door.open or tower.phase ~= "choose" then
				return
			end
			Floor4Service.choose(tower, door)
		end)
	end
end

-- stage 단계 석실로 올라가 trial 시련을 시작(nil = 시련 없이 문이 바로 열림)
local function nextStage(tower, stage: number, trial: string?)
	if tower.hiddenState and Floor4Service.hidden then -- 히든 필드의 되돌리기(떨어지면 섬으로)가 남아 있으면 탑으로 못 올라감
		pcall(Floor4Service.hidden.cleanup, tower)
	end
	tower.token += 1
	tower.stage = math.clamp(stage, 1, Floor4.STAGES)
	tower.hiddenKey = nil
	tower.phase = "trial"
	local room = Gen.room(tower.slot, tower.stage)
	tower.room = room
	connectDoors(tower, room)
	if tower.stage < Floor4.STAGES then
		rollDoors(tower) -- 문양은 처음부터 새겨져 있고(원작: 음각 문양), 시련을 마치면 빛난다
	end
	if trial == "ENDURANCE" then
		trial = ENDURE_KINDS[tower.rng:NextInteger(1, #ENDURE_KINDS)]
	end
	local endure = trial and table.find(ENDURE_KINDS, trial) ~= nil and tower.stage < Floor4.STAGES
	if endure then
		Gen.theme(room, trial, tower.rng) -- 들어서는 순간부터 덥고 · 춥고 · 슬프다
	end
	setArea(tower, room)
	setZone(tower, if endure then trial :: string else room.look)
	refreshName(tower)
	if tower.stage >= Floor4.STAGES then
		portalStage(tower)
	else
		startTrial(tower, trial)
	end
end
Floor4Service.nextStage = nextStage

function trialDone(tower)
	tower.phase = "cleared"
	openDoors(tower)
end
Floor4Service.trialDone = trialDone

-- 지혜의 계단: 함정 미로를 지나면 한 번에 3단계 위
local function wisdom(tower)
	tower.token += 1
	local token = tower.token
	local target = math.min(tower.stage + Floor4.WISDOM_JUMP, Floor4.STAGES)
	local maze = Gen.maze(tower.slot, Floor4.stageY(tower.stage), tower.rng)
	tower.phase = "maze"
	setArea(tower, maze)
	setZone(tower, "WISDOM")
	maze.prompt.ObjectText = string.format("지혜의 계단 · %d단계", target)
	-- 간간이 몬스터(8등급 이하만)
	local W = Floor4.WISDOM
	for _, pos in maze.packs do
		local ids = {}
		for _ = 1, tower.rng:NextInteger(W.packSize[1], W.packSize[2]) do
			table.insert(ids, pickPool(tower.rng, 8))
		end
		local entries = {}
		for i, id in ids do
			table.insert(entries, { id = id, pos = pos + Vector3.new((i - 1) * 2.5, 0, 0) })
		end
		local group = MonsterService.spawnMixed(entries, nil, { nav = maze.nav })
		for _, rec in group.members do
			track(tower, rec)
		end
	end
	-- 함정 셋: 바닥 가시(밟으면 잠깐 뒤 솟음) · 벽의 화살(앞을 지나면 잠깐 뒤 다섯 대) · 흔들리는 도끼 추
	local function strike(p: Player, at: Vector3, root: number?)
		hurt(p, W.spikeMult, at)
		if root and MonsterService.statusPlayer then
			MonsterService.statusPlayer(p, { root = root })
		end
	end
	local function people(): { any }
		local list = {}
		for _, p in memberList(tower) do
			local _, hum, r = charOf(p)
			if hum and r and hum.Health > 0 then
				table.insert(list, { p = p, pos = r.Position })
			end
		end
		return list
	end
	local function inLine(ar, pos: Vector3, half: number): boolean
		local q = ar.cf:PointToObjectSpace(pos)
		return math.abs(q.X) < half and q.Z < 0 and q.Z > -W.cell and q.Y < 12 and q.Y > -2
	end
	task.spawn(function()
		while tower.token == token and not tower.dead do
			local now = os.clock()
			local list = people()
			for _, ax in maze.axes do
				local a = Floor4.axeAngle(Workspace:GetServerTimeNow(), ax.phase)
				local bx, by = math.sin(a) * Floor4.AXE.len, -math.cos(a) * Floor4.AXE.len
				for _, m in list do
					local q = ax.hinge:PointToObjectSpace(m.pos)
					if math.abs(q.Z) < 2.8 and math.abs(q.X - bx) < 4.6 and math.abs(q.Y - by) < 7 and now - (ax.hit[m.p] or 0) > 1.5 then
						ax.hit[m.p] = now
						strike(m.p, m.pos, 0.35)
					end
				end
			end
			for _, sp in maze.spikes do
				if sp.firing or now < sp.armedAt then
					continue
				end
				for _, m in list do
					if flat(m.pos, sp.pos) < 4.9 and math.abs(m.pos.Y - sp.pos.Y) < 6 then
						sp.firing = true
						break
					end
				end
				if sp.firing then
					task.delay(0.35, function()
						if tower.token ~= token then
							return
						end
						K.move(sp.tips, { slide = Vector3.new(0, 4.5, 0), dur = 0.09, ease = "Quad", dir = "Out" })
						for _, m in people() do
							if flat(m.pos, sp.pos) < 5.2 and math.abs(m.pos.Y - sp.pos.Y) < 6 then
								strike(m.p, sp.pos, 0.5)
							end
						end
						task.wait(1.1)
						K.move(sp.tips, { slide = Vector3.new(0, -4.5, 0), dur = 0.4 })
						task.wait(0.7)
						sp.armedAt = os.clock() + 1.0
						sp.firing = false
					end)
				end
			end
			for _, ar in maze.arrows do
				if ar.firing or now < ar.armedAt then
					continue
				end
				for _, m in list do
					if inLine(ar, m.pos, 6) then
						ar.firing = true
						break
					end
				end
				if ar.firing then
					if ar.part then
						ar.part:SetAttribute("FireAt", Workspace:GetServerTimeNow() + 0.55)
					end
					task.delay(0.68, function()
						if tower.token ~= token then
							return
						end
						for _, m in people() do
							if inLine(ar, m.pos, 7.2) then
								strike(m.p, m.pos)
							end
						end
						ar.armedAt = os.clock() + 2.4
						ar.firing = false
					end)
				end
			end
			task.wait(0.1)
		end
	end)
	maze.prompt.Triggered:Connect(function(player)
		if tower.token ~= token or tower.dead or not tower.members[player] then
			return
		end
		clearMonsters(tower)
		nextStage(tower, target, nil) -- 미로가 곧 시련: 올라가면 문이 바로 열린다
	end)
end

-- 운명: 대부분 다른 시련, 가끔 1단계로·5등급·밀실(원작)
local function fate(tower, doorKey: string)
	if tower.special then
		local idx = table.find(CHOICE_DOORS, doorKey) or 1
		local key = Floor4.HIDDEN[idx]
		if Floor4Service.hidden then
			Floor4Service.hidden.enter(tower, key)
			return
		end
	end
	local F = Floor4.FATE
	local roll = tower.forceFate or tower.rng:NextNumber()
	tower.forceFate = nil
	if type(roll) == "string" then
		roll = ({ trial = 0, reset = F.trial + 0.01, rare5 = F.trial + F.reset + 0.01, locked = 0.999 })[roll] or 0
	end
	if roll < F.trial then
		local kind = KINDS[tower.rng:NextInteger(1, #KINDS)]
		if kind == "WISDOM" then
			wisdom(tower)
		else
			nextStage(tower, tower.stage + 1, kind)
		end
	elseif roll < F.trial + F.reset then
		nextStage(tower, 1, "COURAGE") -- 1단계로 되돌아간다
	elseif roll < F.trial + F.reset + F.rare5 then
		nextStage(tower, tower.stage + 1, "RARE5")
	else
		-- 밀실: 아무것도 없는 좁은 방에 갇혔다가 풀려난다
		tower.token += 1
		local token = tower.token
		local cell = Gen.cell(tower.slot, Floor4.stageY(tower.stage))
		tower.phase = "locked"
		setArea(tower, cell)
		setZone(tower, "LOCKED")
		task.delay(Floor4.LOCK_TIME, function()
			if tower.token == token and not tower.dead then
				nextStage(tower, tower.stage + 1, nil)
			end
		end)
	end
end

function Floor4Service.choose(tower, door)
	tower.phase = "moving"
	Gen.lockDoors(tower.room)
	local kind = door.kind
	if kind == "FATE" then
		fate(tower, door.key)
	elseif kind == "WISDOM" then
		wisdom(tower)
	else
		nextStage(tower, tower.stage + 1, kind)
	end
end

function startTrial(tower, trial: string?)
	if trial == "COURAGE" then
		courage(tower)
	elseif trial == "ENDURANCE" or trial == "HEAT" or trial == "COLD" or trial == "GRIEF" then
		endurance(tower, if trial == "ENDURANCE" then nil else trial)
	elseif trial == "RARE5" then
		rare5(tower)
	else
		trialDone(tower)
	end
end
Floor4Service.startTrial = startTrial

---------------------------------------------------------------- 탑 열기·닫기
local function freeSlot(): number?
	for i = 0, Floor4.SLOTS - 1 do
		if not towers[i] then
			return i
		end
	end
	return nil
end

local function destroyTower(tower)
	tower.dead = true
	tower.token += 1
	clearMonsters(tower)
	if Floor4Service.hidden and tower.hiddenState then
		pcall(Floor4Service.hidden.cleanup, tower)
	end
	for _, obj in { tower.area, tower.room } do
		if obj and obj.model and obj.model.Parent then
			obj.model:Destroy()
		end
	end
	for _, m in tower.extras do
		if m.Parent then
			m:Destroy()
		end
	end
	towers[tower.slot] = nil
end

local function openTower(): any
	local slot = freeSlot()
	if not slot then
		return nil
	end
	local tower = {
		slot = slot, created = os.clock(), rng = Random.new(), members = {} :: { [Player]: boolean },
		stage = 1, phase = "trial", token = 0, monsters = {}, extras = {}, room = nil, area = nil, zone = "ROOM",
		special = false, dead = false,
	}
	towers[slot] = tower
	return tower
end

-- 3층 마녀의 숲 한가운데 포탈로 들어왔을 때
function Floor4Service.enter(player: Player): boolean
	local ch = player.Character
	if not ch then
		return false
	end
	-- 5분 안에 열린 탑이 있으면 합류(원작), 없으면 새 탑
	local join = nil
	local now = os.clock()
	for _, t in towers do
		if not t.dead and now - t.created < Floor4.JOIN_WINDOW and (not join or t.created > join.created) then
			join = t
		end
	end
	local fresh = false
	if not join then
		join = openTower()
		fresh = true
	end
	if not join then
		notify(player, "탑의 문이 닫혀 있다", "warn")
		return false
	end
	if not DungeonRun.inRun(player) then
		DungeonRun.start(player)
	end
	DungeonRun.setFloor(player, 4, nil)
	join.members[player] = true
	player:SetAttribute("TowerSlot", join.slot)
	player:SetAttribute("Floor4Zone", join.zone)
	if fresh then
		nextStage(join, 1, "COURAGE") -- 들어서자마자 첫 시련으로 몬스터가 쏟아진다(원작)
		-- 1단계 석실 남쪽 문 앞: 들어온 포탈(여기서 기다리기 = 귀환)
		local o = Floor4.slotOrigin(join.slot)
		local at = Vector3.new(o.X + 22, Floor4.stageY(1) + 2, o.Z + Floor4.ROOM / 2 - 8) -- 문 정면이면 들어오자마자 내 뒤 카메라를 가림 → 문 옆
		local gate = PortalGate.stand("EntryPortal", at, Vector3.new(o.X, at.Y, o.Z), 3.6, join.room.model)
		DungeonRun.addWaitPrompt(gate)
	else
		local ch2 = player.Character
		if ch2 and join.area then
			ch2:PivotTo(join.area.arrive)
			Remotes.RunEvent:FireClient(player, { t = "face", look = join.area.arrive.LookVector })
		end
	end
	player:SetAttribute("RunFloorName", stageName(join))
	return true
end

function Floor4Service.towerOf(player: Player)
	for _, t in towers do
		if t.members[player] then
			return t
		end
	end
	return nil
end

-- 탑을 떠난 사람(귀환·쓰러짐·나감)을 무리에서 빼고, 아무도 없으면 탑을 치운다
local function tick()
	for _, tower in towers do
		if tower.dead then
			continue
		end
		for p in tower.members do
			local _, _, root = charOf(p)
			local gone = not p.Parent or not DungeonRun.inRun(p)
			if not gone and root and not tower.moving and tower.hiddenKey ~= "GARDEN" then -- 뒤집힌 정원은 떨어지면 섬으로 되돌린다(Floor4Hidden)
				gone = not Floor4.contains(root.Position) or Floor4.slotAt(root.Position) ~= tower.slot
			end
			if gone then
				tower.members[p] = nil
				if p.Parent then
					p:SetAttribute("TowerSlot", nil)
					p:SetAttribute("Floor4Zone", nil)
				end
				if Floor4Service.hidden then
					pcall(Floor4Service.hidden.memberLeft, p)
				end
			end
		end
		if next(tower.members) == nil and os.clock() - tower.created > 3 then
			destroyTower(tower)
		end
	end
end

---------------------------------------------------------------- 테스트(개발 명령)
-- /f4 [단계] [시련]  — 시련: COURAGE·ENDURANCE·HEAT·COLD·GRIEF·RARE5·WISDOM·FATE·SPECIAL·LOCKED·RESET·TRIAL·RARE5FATE / 히든: LARKAZ·ARENA·GARDEN
function Floor4Service.debug(player: Player, args: { string }): string
	local tower = Floor4Service.towerOf(player)
	local entered = false
	if not tower then
		Floor4Service.enter(player)
		tower = Floor4Service.towerOf(player)
		entered = true
	end
	if not tower then
		return "탑 없음"
	end
	local stage = tonumber(args[1])
	local kind = args[2] and args[2] ~= "" and string.upper(args[2]) or nil
	if entered and not stage and not kind then
		return "1단계"
	end
	if kind and Floor4.HIDDEN_NAME[kind] and Floor4Service.hidden then
		if stage then
			tower.stage = stage
		end
		Floor4Service.hidden.enter(tower, kind)
		return Floor4.HIDDEN_NAME[kind]
	elseif kind == "SPECIAL" then
		tower.forceSpecial = true
		clearMonsters(tower)
		nextStage(tower, stage or tower.stage, nil)
		return "특수 단계"
	elseif kind == "FATE" or kind == "WISDOM" or kind == "DOOR" then
		tower.forceDoor = if kind == "DOOR" then nil else kind
		clearMonsters(tower)
		nextStage(tower, stage or tower.stage, nil)
		return "문: " .. (kind or "")
	elseif kind == "LOCKED" or kind == "RESET" or kind == "TRIAL" then
		tower.forceFate = string.lower(kind)
		tower.forceDoor = "FATE"
		clearMonsters(tower)
		nextStage(tower, stage or tower.stage, nil)
		return "운명: " .. kind
	elseif kind == "RARE5FATE" then
		tower.forceFate = "rare5"
		tower.forceDoor = "FATE"
		clearMonsters(tower)
		nextStage(tower, stage or tower.stage, nil)
		return "운명: 5등급"
	end
	clearMonsters(tower)
	nextStage(tower, stage or tower.stage, kind or "COURAGE")
	return string.format("%d단계 %s", tower.stage, kind or "COURAGE")
end

function Floor4Service.start()
	task.defer(Gen.publishPreload)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local ok, err = pcall(tick)
			if not ok then
				warn("[Floor4] 탑 정리 오류:", err)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		for _, t in towers do
			t.members[player] = nil
		end
	end)
end

return Floor4Service
