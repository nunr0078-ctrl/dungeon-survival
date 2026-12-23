-- 던전 한 판(런) (12-02 확정 규칙)
--   광장에서 1층에 들어가면 시작 → 최대 1시간(12-03 변경). 층은 같은 서버 안 구역(포탈 이동)
--   끝나는 법: 10층 클리어 / 포탈 근처에서 「던전이 끝날 때까지 기다리기」(바로 귀환) / 1시간 끝 귀환 — 둘 다 손실 없음
--   쓰러짐: 15초 안에 파티원이 일으켜 세우지 않으면 광장 귀환 + 이번 판 파밍물 전부 그 자리에 떨굼(누구나 주움)
--   「이번 판 파밍물」 = 판 시작 뒤 늘어난 마석 + 새로 주운(흡수 안 한) 정수 + 새로 주운 희귀 보물(12-04). 장비는 5단계 뒤에 더한다
-- 클라이언트에는 플레이어 속성으로 알려 준다:
--   RunEndsAt(서버 시각) · RunFloor · RunFloorName · FloorAt(서버 시각) · DownedUntil(서버 시각) · ReviveBy(일으키는 사람)·ReviveAt
--   층별 제한 시간은 없다(원작처럼 원하는 층에서 계속 사냥 가능). 1시간 안에 10층까지 깨지게 층 길이로 맞출 뿐
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local Dungeon = require(ReplicatedStorage.Shared.Config.Dungeon)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local Treasures = require(ReplicatedStorage.Shared.Config.Treasures)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local CombatService = require(script.Parent.CombatService)
local EssenceService = require(script.Parent.EssenceService)
local QuestService = require(script.Parent.QuestService)

local DungeonRun = {}
local runs: { [Player]: any } = {}
local lootFolder: Folder

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function charParts(player: Player)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	return ch, hum, root
end

local function plazaCFrame(): CFrame
	local spawn = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	if spawn then
		return spawn.CFrame + Vector3.new(0, 4, 0)
	end
	return CFrame.new(0, 6, 0)
end

-- 12-16 밤 사용자: 튜토리얼 사냥(5마리)을 마치면 자동 귀환 → 바로 하르만 앞으로(다음 단계가 「하르만에게 마석 팔기」)
local function merchantCFrame(): CFrame?
	local pos = Workspace:GetAttribute("TownNpc_Merchant")
	if typeof(pos) ~= "Vector3" then
		return nil
	end
	local plaza = plazaCFrame().Position
	local dir = Vector3.new(plaza.X - pos.X, 0, plaza.Z - pos.Z)
	dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(0, 0, 1)
	local at = pos + dir * 7 + Vector3.new(0, 3, 0)
	return CFrame.lookAt(at, Vector3.new(pos.X, at.Y, pos.Z))
end
DungeonRun.merchantCFrame = merchantCFrame

function DungeonRun.get(player: Player)
	return runs[player]
end

function DungeonRun.inRun(player: Player): boolean
	return runs[player] ~= nil
end

---------------------------------------------------------------- 이번 판 파밍물
-- 마석은 등급별 표(12-05): { ["9"] = 개수 } — 판 시작 때 찍어 둔 표와 비교
local function msSnap(d)
	return table.clone(d.manastones or {})
end

-- 판 시작 뒤 늘어난 마석(등급별 표), 판 시작 때 없던(=이번 판에 주운) 흡수 전 정수, 늘어난 희귀 보물(id → 개수)
local function lootOf(player: Player, run)
	local d = PlayerData.get(player)
	if not d then
		return {}, {}, {}, {}, {}
	end
	local ms = {}
	for _, g in Manastones.GRADES do
		local k = tostring(g)
		local gained = Manastones.count(d, g) - ((run.startManastone or {})[k] or 0)
		if gained > 0 then
			ms[k] = gained
		end
	end
	local ess = {}
	for _, it in d.essenceInv do
		if not run.startUids[it.uid] then
			table.insert(ess, it)
		end
	end
	local tr, mats = {}, {}
	for id, c in d.items or {} do
		local gained = c - ((run.startItems or {})[id] or 0)
		if gained > 0 then
			if Treasures.isTreasure(id) then
				tr[id] = gained
			elseif Materials.fromItemId(id) then
				mats[id] = gained -- 장비 소재(12-04)
			end
		end
	end
	local gear = {} -- 판 시작 때 없던 장비(12-04)
	for _, it in d.equipment or {} do
		if not (run.startGear or {})[it.uid] then
			table.insert(gear, it)
		end
	end
	return ms, ess, tr, mats, gear
end

DungeonRun.onGearChanged = nil :: ((Player) -> ())? -- EquipmentService 가 넣는다(장비·소재가 바뀌면 화면에 다시 보냄)

local function gearSet(d)
	local s = {}
	for _, it in d.equipment or {} do
		s[it.uid] = true
	end
	return s
end

-- 희귀 보물을 바닥에 떨구는 함수(TreasureService 가 넣는다)
DungeonRun.dropTreasure = nil :: ((string, Vector3) -> ())?

-- 미믹 정수 [보물창고](원작: 개인 아공간 창고): 지금까지 주운 파밍물을 창고에 넣은 셈 — 쓰러져도 떨구지 않는다(설계)
function DungeonRun.secureLoot(player: Player): boolean
	local run = runs[player]
	local d = PlayerData.get(player)
	if not run or not d then
		return false
	end
	run.startManastone = msSnap(d)
	for _, it in d.essenceInv do
		run.startUids[it.uid] = true
	end
	run.startItems = table.clone(d.items or {})
	run.startGear = gearSet(d)
	return true
end

-- 바닥에 떨군 마석 더미: 누구나 주울 수 있다
local function spawnManastonePile(stones, pos: Vector3) -- stones = { ["등급"] = 개수 }
	local amount = Manastones.sum(stones)
	local pile = Instance.new("Part")
	pile.Name = "ManastonePile"
	pile.Shape = Enum.PartType.Ball
	pile.Size = Vector3.new(1.4, 1.4, 1.4)
	pile.Material = Enum.Material.Neon
	pile.Color = Color3.fromRGB(150, 132, 186)
	pile.Anchored = true
	pile.CanCollide = false
	pile.CanQuery = false
	pile.CanTouch = false
	pile.CFrame = CFrame.new(pos + Vector3.new(0, 1.2, 0))
	local light = Instance.new("PointLight")
	light.Color = pile.Color
	light.Range = 9
	light.Brightness = 1.5
	light.Parent = pile
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "줍기"
	prompt.ObjectText = "마석 " .. amount .. "개 (" .. Manastones.format(stones) .. ")"
	prompt.HoldDuration = 0 -- 12-23 톡 눌러도 바로 줍기
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = pile
	pile.Parent = lootFolder
	TweenService:Create(pile, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		CFrame = pile.CFrame + Vector3.new(0, 0.5, 0),
	}):Play()
	prompt.Triggered:Connect(function(p)
		if not pile.Parent or pile:GetAttribute("Taken") then
			return
		end
		pile:SetAttribute("Taken", true)
		PlayerData.update(p, function(d)
			for k, c in stones do
				Manastones.add(d, tonumber(k) :: number, c)
			end
		end)
		notify(p, "마석 +" .. amount .. " (" .. Manastones.format(stones) .. ")", "reward")
		pile:Destroy()
	end)
	task.delay(Dungeon.LOOT_LIFE, function()
		if pile.Parent then
			pile:Destroy()
		end
	end)
end

-- 쓰러진 자리에 떨군 장비·소재 꾸러미: 누구나 주울 수 있다(12-04)
local function spawnGearBundle(mats, gear, pos: Vector3)
	local bag = Instance.new("Part")
	bag.Name = "GearBundle"
	bag.Size = Vector3.new(1.6, 1.2, 1.6)
	bag.Material = Enum.Material.Fabric
	bag.Color = Color3.fromRGB(120, 92, 60)
	bag.Anchored = true
	bag.CanCollide = false
	bag.CanQuery = false
	bag.CanTouch = false
	bag.CFrame = CFrame.new(pos + Vector3.new(0, 0.8, 0))
	local count = #gear
	for _, n in mats do
		count += n
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "줍기"
	prompt.ObjectText = "장비·소재 꾸러미 (" .. count .. ")"
	prompt.HoldDuration = 0 -- 12-23 톡 눌러도 바로 줍기
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = bag
	local taken = false
	prompt.Triggered:Connect(function(picker: Player)
		if taken then
			return
		end
		taken = true
		PlayerData.update(picker, function(d)
			for id, n in mats do
				d.items[id] = (d.items[id] or 0) + n
			end
			d.equipment = d.equipment or {}
			for _, it in gear do
				table.insert(d.equipment, it)
			end
		end)
		notify(picker, string.format("꾸러미를 주웠다 (장비 %d · 소재 %d)", #gear, count - #gear), "reward")
		if DungeonRun.onGearChanged then
			task.spawn(DungeonRun.onGearChanged, picker)
		end
		bag:Destroy()
	end)
	bag.Parent = lootFolder
	task.delay(600, function()
		if bag.Parent then
			bag:Destroy()
		end
	end)
end

-- 파밍물 잃기. frac = 잃는 비율(1 = 전부). dropAt 이 있으면 그 자리에 떨구고, 없으면 사라진다
local function loseLoot(player: Player, run, frac: number, dropAt: Vector3?)
	local ms, ess, tr, mats, gear = lootOf(player, run)
	local lostMsT, lostMs = {}, 0
	for k, c in ms do
		local n = if frac >= 1 then c else math.floor(c * frac + math.random())
		if n > 0 then
			lostMsT[k] = n
			lostMs += n
		end
	end
	-- 장비 소재·새 장비(12-04): 비율만큼 잃는다
	local lostMats, nMats = {}, 0
	for id, c in mats do
		local n = if frac >= 1 then c else math.floor(c * frac + math.random())
		if n > 0 then
			lostMats[id] = n
			nMats += n
		end
	end
	local lostGear = {}
	for _, it in gear do
		if frac >= 1 or math.random() < frac then
			table.insert(lostGear, it)
		end
	end
	local lost = {}
	for _, it in ess do
		if frac >= 1 or math.random() < frac then
			table.insert(lost, it)
		end
	end
	local lostTr, nTr = {}, 0
	for id, c in tr do
		local n = if frac >= 1 then c else math.floor(c * frac + math.random())
		if n > 0 then
			lostTr[id] = n
			nTr += n
		end
	end
	if lostMs <= 0 and #lost == 0 and nTr == 0 and nMats == 0 and #lostGear == 0 then
		return 0, 0, 0
	end
	local lostGearSet = {}
	for _, it in lostGear do
		lostGearSet[it.uid] = true
	end
	local lostSet = {}
	for _, it in lost do
		lostSet[it.uid] = true
	end
	PlayerData.update(player, function(d)
		for k, n in lostMsT do
			Manastones.add(d, tonumber(k) :: number, -math.min(n, Manastones.count(d, tonumber(k) :: number)))
		end
		for i = #d.essenceInv, 1, -1 do
			if lostSet[d.essenceInv[i].uid] then
				table.remove(d.essenceInv, i)
			end
		end
		for id, n in lostTr do
			d.items[id] = math.max(0, (d.items[id] or 0) - n)
			if d.items[id] == 0 then
				d.items[id] = nil
			end
		end
		for id, n in lostMats do
			d.items[id] = math.max(0, (d.items[id] or 0) - n)
			if d.items[id] == 0 then
				d.items[id] = nil
			end
		end
		for i = #(d.equipment or {}), 1, -1 do
			if lostGearSet[d.equipment[i].uid] then
				table.remove(d.equipment, i)
			end
		end
		for slot, uid in d.equipped or {} do
			if lostGearSet[uid] then
				d.equipped[slot] = nil
			end
		end
	end)
	if (nMats > 0 or #lostGear > 0) and DungeonRun.onGearChanged then
		task.spawn(DungeonRun.onGearChanged, player)
		PlayerData.bumpStats(player)
	end
	if nTr > 0 then -- 상점 대화가 보는 보물 개수·값
		local d = PlayerData.get(player)
		local n, value = Treasures.count(d and d.items)
		player:SetAttribute("TreasureCount", n)
		player:SetAttribute("TreasureValue", value)
	end
	if dropAt then
		local n = 0
		local function spot(): Vector3
			n += 1
			local a = n * 2.4
			return dropAt + Vector3.new(math.cos(a), 0, math.sin(a)) * (1.5 + n * 0.6)
		end
		if lostMs > 0 then
			spawnManastonePile(lostMsT, spot())
		end
		for _, it in lost do
			if Essences.list[it.id] then
				EssenceService.spawnOrb(it.id, it.color, spot())
			end
		end
		if nMats > 0 or #lostGear > 0 then
			spawnGearBundle(lostMats, lostGear, spot())
		end
		if DungeonRun.dropTreasure then
			for id, n in lostTr do
				for _ = 1, n do
					DungeonRun.dropTreasure(id, spot())
				end
			end
		end
	end
	return lostMs, #lost, nTr, nMats + #lostGear
end

-- 10층 길티고스 [원죄 포식](원작: 탐험가는 마석을 뱉거나 낮은 확률로 가진 정수를 떨군다) — 이번 판 파밍물에서만 뺀다
-- ms = 뱉을 마석 수, essChance = 정수 하나 떨굴 확률. 반환: 뱉은 마석, 떨군 정수 수
function DungeonRun.spit(player: Player, ms: number, essChance: number, dropAt: Vector3): (number, number)
	local run = runs[player]
	if not run then
		return 0, 0
	end
	local have, ess = lootOf(player, run)
	-- 이번 판에 얻은 마석에서 무작위 등급으로 ms개
	local pool = {}
	for k, c in have do
		for _ = 1, c do
			table.insert(pool, k)
		end
	end
	local outT, outMs = {}, 0
	for _ = 1, math.min(#pool, ms) do
		local k = table.remove(pool, math.random(#pool))
		outT[k] = (outT[k] or 0) + 1
		outMs += 1
	end
	local drop = nil
	if #ess > 0 and math.random() < essChance then
		drop = ess[math.random(1, #ess)]
	end
	if outMs <= 0 and not drop then
		return 0, 0
	end
	PlayerData.update(player, function(d)
		for k, n in outT do
			Manastones.add(d, tonumber(k) :: number, -math.min(n, Manastones.count(d, tonumber(k) :: number)))
		end
		if drop then
			for i = #d.essenceInv, 1, -1 do
				if d.essenceInv[i].uid == drop.uid then
					table.remove(d.essenceInv, i)
				end
			end
		end
	end)
	local a = math.random() * math.pi * 2
	if outMs > 0 then
		spawnManastonePile(outT, dropAt + Vector3.new(math.cos(a), 0, math.sin(a)) * 3)
	end
	if drop and Essences.list[drop.id] then
		EssenceService.spawnOrb(drop.id, drop.color, dropAt + Vector3.new(-math.cos(a), 0, -math.sin(a)) * 3)
	end
	return outMs, if drop then 1 else 0
end

---------------------------------------------------------------- 시작·층·끝
DungeonRun.floorListeners = {} :: { (Player, number, string?, any) -> () } -- 층에 들어설 때(1~7층 균열 3% 등)
DungeonRun.clearListeners = {} :: { (Player) -> () } -- 10층 클리어(하드 클리어 업적, 12-11)
DungeonRun.transferOut = nil :: ((Player, any) -> boolean)? -- 던전 서버에서 판이 끝나면 마을 서버로(ServerService, 12-11)
DungeonRun.downListeners = {} :: { (Player) -> () } -- 쓰러질 때(PvP 쓰러뜨린 사람 판정, 12-11)
DungeonRun.deathListeners = {} :: { (Player) -> () } -- 실제로 죽었을 때(쓰러져 15초·바로 사망 — 플레이어 처치·파티원 사망 업적, 12-11)
DungeonRun.finishListeners = {} :: { (Player, string) -> () } -- 판이 끝남(이유와 함께 — 오늘의 목표, 12-19)
DungeonRun.reviveListeners = {} :: { (Player, Player?) -> () } -- 일으켜 세워졌을 때(누가)
function DungeonRun.setFloor(player: Player, floor: number, region: string?)
	local run = runs[player]
	if not run then
		return
	end
	run.floor = floor
	run.region = region
	local name = Dungeon.floorName(floor, region)
	run.maxFloor = math.max(run.maxFloor or 0, floor)
	if run.floors and run.floors[#run.floors] ~= name then
		table.insert(run.floors, name)
	end
	player:SetAttribute("RunFloor", floor)
	player:SetAttribute("RunFloorName", name)
	player:SetAttribute("FloorAt", now())
	Remotes.RunEvent:FireClient(player, { t = "floor", floor = floor, name = name })
	for _, f in DungeonRun.floorListeners do
		task.spawn(f, player, floor, region, run)
	end
end

function DungeonRun.start(player: Player)
	if runs[player] then
		return runs[player]
	end
	local d = PlayerData.get(player)
	if not d then
		return nil
	end
	local uids = {}
	for _, it in d.essenceInv do
		uids[it.uid] = true
	end
	local t = now()
	local run = { startedAt = t, endsAt = t + Dungeon.RUN_TIME, floor = 0, startManastone = msSnap(d), startUids = uids, startItems = table.clone(d.items or {}), startGear = gearSet(d), downed = false,
		-- 결산창: 처치(이름 → 마리), 얻은 경험치, 시작 레벨, 들른 층(순서대로)
		kills = {}, killOrder = {}, exp = 0, startLevel = d.level, maxFloor = 0, floors = {} }
	runs[player] = run
	player:SetAttribute("RunEndsAt", run.endsAt)
	DungeonRun.setFloor(player, 1, nil)
	QuestService.progress(player, "enterDungeon") -- 초보자 퀘스트(12-10)
	return run
end

local function clearAttributes(player: Player)
	for _, k in { "RunEndsAt", "RunFloor", "RunFloorName", "FloorAt", "DownedUntil", "ReviveBy", "ReviveAt", "OrcStones", "AbyssKey" } do
		player:SetAttribute(k, nil)
	end
end

local function removeRevivePrompt(player: Player)
	local _, _, root = charParts(player)
	local p = root and root:FindFirstChild("RevivePrompt")
	if p then
		p:Destroy()
	end
end

-- 결산창에 보낼 이번 판 요약(떨구기 전에 잰다). 값은 상점 판매가로 어림한다(정수는 팔 곳이 없어 값 없음)
local function summaryOf(player: Player, run, reason: string)
	local ms, ess, tr = lootOf(player, run)
	local msCount, msGold = Manastones.sum(ms)
	local d = PlayerData.get(player)
	local essList = {}
	for _, it in ess do
		local e = Essences.list[it.id]
		table.insert(essList, { name = e and e.name or it.id, grade = e and e.grade or 9 })
	end
	table.sort(essList, function(a, b)
		return a.grade < b.grade
	end)
	local trList, trGold = {}, 0
	for id, c in tr do
		local def = Treasures.list and Treasures.list[id]
		local price = def and def.price or 0
		trGold += price * c
		table.insert(trList, { name = def and def.name or id, count = c, price = price })
	end
	table.sort(trList, function(a, b)
		return a.price > b.price
	end)
	local _, _, _, mats, gear = lootOf(player, run)
	local matList = {}
	for itemId, c in mats do
		local m = Materials.list[Materials.fromItemId(itemId) or ""]
		if m then
			table.insert(matList, { name = m.name, count = c, tier = m.tier })
		end
	end
	table.sort(matList, function(a, b)
		return a.tier > b.tier
	end)
	local gearList = {}
	for _, it in gear do
		table.insert(gearList, { name = Equipment.displayName(it), tier = it.tier or 6, numbers = it.numbers })
	end
	table.sort(gearList, function(a, b)
		return (a.numbers and 1 or 0) * 10 + a.tier > (b.numbers and 1 or 0) * 10 + b.tier
	end)
	local kills, total = {}, 0
	for _, name in run.killOrder do
		local k = run.kills[name]
		total += k.count
		table.insert(kills, { name = name, count = k.count, grade = k.grade, rank = k.rank })
	end
	table.sort(kills, function(a, b)
		if a.grade ~= b.grade then
			return a.grade < b.grade
		end
		return a.count > b.count
	end)
	return {
		reason = reason,
		seconds = math.floor(now() - run.startedAt),
		maxFloor = run.maxFloor or run.floor,
		floors = run.floors or {},
		exp = run.exp or 0,
		levelFrom = run.startLevel or (d and d.level) or 1,
		levelTo = d and d.level or 1,
		manastone = msCount,
		manastoneGold = msGold,
		manastoneText = Manastones.format(ms),
		essences = essList,
		treasures = trList,
		treasureGold = trGold,
		kills = kills,
		killTotal = total,
		materials = matList,
		gear = gearList,
	}
end

-- reason: "leave"(포탈로 나감, 손실 없음·이동은 부른 쪽) / "clear" / "wait"(포탈 근처에서 끝날 때까지 기다리기)
--   / "timeout"(1시간 끝, 손실 없음) / "death"(전부 떨굼) / "tutorial"(튜토리얼 사냥 끝 자동 귀환, 손실 없음 → 하르만 앞)
function DungeonRun.finish(player: Player, reason: string)
	local run = runs[player]
	if not run then
		return
	end
	runs[player] = nil
	local lostMs, lostEss, lostTr, lostGear = 0, 0, 0, 0
	local _, hum, root = charParts(player)
	local summary = summaryOf(player, run, reason)
	if reason == "timeout" and Dungeon.TIMEOUT_LOSS > 0 then
		lostMs, lostEss, lostTr, lostGear = loseLoot(player, run, Dungeon.TIMEOUT_LOSS, nil)
	elseif reason == "death" then
		lostMs, lostEss, lostTr, lostGear = loseLoot(player, run, 1, root and root.Position)
	end
	if run.downed then
		CombatService.setDowned(player, 0)
		removeRevivePrompt(player)
		if hum then
			hum.Sit = false
			hum.JumpPower = run.jumpPower or hum.JumpPower
		end
	end
	clearAttributes(player)
	if reason == "death" then
		for _, f in DungeonRun.deathListeners do
			task.spawn(f, player)
		end
	end
	if reason == "clear" then -- 명예의 전당 「최다 클리어」(12-05): 10층 클리어 횟수 — 하드 서버 클리어는 따로(hardClears, 12-11)
		local hard = Workspace:GetAttribute("HardServer") == true
		PlayerData.update(player, function(d)
			d.hof = d.hof or { clears = 0, robux = 0 }
			if hard then
				d.hof.hardClears = (d.hof.hardClears or 0) + 1
			else
				d.hof.clears = (d.hof.clears or 0) + 1
			end
		end)
		for _, f in DungeonRun.clearListeners do
			task.spawn(f, player)
		end
	end
	for _, f in DungeonRun.finishListeners do -- 12-19 오늘의 목표 「살아 돌아오기」
		task.spawn(f, player, reason)
	end
	if reason ~= "leave" then
		local ch = player.Character
		if ch then
			-- 12-10 사용자: 던전에서 나오면 마을이 밝아지기까지 오래 걸림 → 옮기기 전에 광장 둘레를 미리 받아 둔다
			local dest = (reason == "tutorial" and merchantCFrame()) or plazaCFrame()
			pcall(player.RequestStreamAroundAsync, player, dest.Position, 2)
			ch:PivotTo(dest)
		end
		if hum and hum.Health > 0 then
			hum.Health = hum.MaxHealth
		end
	end
	summary.lostMs, summary.lostEss, summary.lostTr, summary.lostGear = lostMs, lostEss, lostTr, lostGear
	local endEvent = { t = "end", reason = reason, lostMs = lostMs, lostEss = lostEss, lostTr = lostTr, summary = summary }
	-- 12-11 던전 서버: 판이 끝나면 원래 마을 서버로 옮겨 가고, 결산창은 마을에 도착해서 뜬다
	if DungeonRun.transferOut and DungeonRun.transferOut(player, endEvent) then
		if reason ~= "leave" then
			QuestService.progress(player, "returnTown")
		end
		return
	end
	Remotes.RunEvent:FireClient(player, endEvent)
	if reason ~= "leave" then
		QuestService.progress(player, "returnTown") -- 초보자 퀘스트(12-10): 광장으로 돌아옴
	end
end

-- 포탈 근처에서 나가기(12-03): 원작은 층이 닫힐 때까지 기다려야 도시로 돌아간다 → 「던전이 끝날 때까지 기다리기」로
-- 이름 붙이고, 누르면 기다린 셈 치고 바로 판이 끝난다(손실 없음). 포탈 구슬마다 붙인다(들어가기는 E, 이건 F)
function DungeonRun.addWaitPrompt(part: BasePart)
	if part:FindFirstChild("WaitPrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "WaitPrompt"
	prompt.ActionText = "던전이 끝날 때까지 기다리기"
	prompt.ObjectText = "광장으로 귀환"
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.HoldDuration = 1
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.UIOffset = Vector2.new(0, 72)
	prompt.Parent = part
	prompt.Triggered:Connect(function(player)
		local run = runs[player]
		if run then
			if not run.downed then
				DungeonRun.finish(player, "wait")
			end
		else
			-- 판 밖에서 온 경우(개발자 이동 등)에도 F 를 누르면 광장으로 돌아간다 — 전에는 아무 일도 없어 F 가 안 먹는 것처럼 보였다
			local ch = player.Character
			if ch then
				ch:PivotTo(plazaCFrame())
			end
		end
	end)
end

---------------------------------------------------------------- 쓰러짐·일으켜 세우기
local function revive(player: Player, by: Player?)
	local run = runs[player]
	if not run or not run.downed then
		return
	end
	run.downed = false
	player:SetAttribute("DownedUntil", nil)
	player:SetAttribute("ReviveBy", nil)
	player:SetAttribute("ReviveAt", nil)
	removeRevivePrompt(player)
	CombatService.setDowned(player, 0)
	local _, hum = charParts(player)
	if hum then
		hum.Sit = false
		hum.JumpPower = run.jumpPower or hum.JumpPower
		hum.Health = math.max(hum.Health, hum.MaxHealth * Dungeon.REVIVE_HP)
	end
	Remotes.RunEvent:FireClient(player, { t = "revived", by = by and by.DisplayName })
	for _, f in DungeonRun.reviveListeners do
		task.spawn(f, player, by)
	end
end
DungeonRun.revive = revive

DungeonRun.instantDeath = nil :: ((Player) -> boolean)? -- 바로 사망하는 곳(7층 불멸의 땅)
local function down(player: Player): boolean
	local run = runs[player]
	if not run then
		return false -- 던전 판 밖(광장 등)은 원래대로 죽는다
	end
	if run.downed then
		return true
	end
	if CombatService.tryAltar and CombatService.tryAltar(player) then -- 이블루스 정수 [이교 제단]: 쓰러지는 대신 제단 위에서 부활
		return true
	end
	if DungeonRun.instantDeath and DungeonRun.instantDeath(player) then -- 7층 불멸의 땅 [기회박탈]: 쓰러짐 없이 바로 사망
		task.defer(DungeonRun.finish, player, "death")
		return true
	end
	run.downed = true
	local token = {}
	run.downToken = token
	CombatService.setDowned(player, Dungeon.DOWNED_TIME)
	player:SetAttribute("DownedUntil", now() + Dungeon.DOWNED_TIME)
	local _, hum, root = charParts(player)
	if hum then
		run.jumpPower = hum.JumpPower
		hum.UseJumpPower = true
		hum.JumpPower = 0 -- 뛰어서 일어나지 못하게
		hum.Sit = true
	end
	if root then -- 파티원이 다가와 누르고 있으면 일으켜 세운다(내 화면에선 클라이언트가 숨김)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "RevivePrompt"
		prompt.ActionText = "일으켜 세우기"
		prompt.ObjectText = player.DisplayName
		prompt.HoldDuration = Dungeon.REVIVE_HOLD
		prompt.MaxActivationDistance = 9
		prompt.RequiresLineOfSight = false
		prompt.Parent = root
		prompt.PromptButtonHoldBegan:Connect(function(by)
			if by ~= player then
				player:SetAttribute("ReviveBy", by.DisplayName)
				player:SetAttribute("ReviveAt", now())
			end
		end)
		prompt.PromptButtonHoldEnded:Connect(function(by)
			if player:GetAttribute("ReviveBy") == by.DisplayName then
				player:SetAttribute("ReviveBy", nil)
				player:SetAttribute("ReviveAt", nil)
			end
		end)
		prompt.Triggered:Connect(function(by)
			if by ~= player and runs[by] and not runs[by].downed then
				revive(player, by)
			end
		end)
	end
	Remotes.RunEvent:FireClient(player, { t = "down", seconds = Dungeon.DOWNED_TIME })
	for _, f in DungeonRun.downListeners do
		task.spawn(f, player)
	end
	task.delay(Dungeon.DOWNED_TIME, function()
		local r = runs[player]
		if r and r.downed and r.downToken == token then
			DungeonRun.finish(player, "death")
		end
	end)
	return true
end
DungeonRun.down = down

---------------------------------------------------------------- 시작
function DungeonRun.init()
	lootFolder = Instance.new("Folder")
	lootFolder.Name = "DroppedLoot"
	lootFolder.Parent = Workspace

	CombatService.onLethal = down

	-- 결산창: 이번 판 처치·경험치
	PlayerData.onExp = function(player: Player, amount: number)
		local run = runs[player]
		if run then
			run.exp = (run.exp or 0) + amount
		end
	end
	local MonsterService = require(script.Parent.MonsterService)
	table.insert(MonsterService.killListeners, function(rec, damagers)
		local def = rec.def
		if def.dummy then
			return
		end
		for player, dmg in damagers do
			local run = runs[player]
			if run and dmg > 0 then
				local k = run.kills[def.name]
				if not k then
					k = { count = 0, grade = def.grade or 9, rank = def.rank }
					run.kills[def.name] = k
					table.insert(run.killOrder, def.name)
				end
				k.count += 1
			end
		end
	end)

	Remotes.RunAction.OnServerEvent:Connect(function(player: Player, action: any)
		if action == "giveup" then
			local run = runs[player]
			if run and run.downed then
				DungeonRun.finish(player, "death")
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		runs[player] = nil
	end)
	-- 쓰러짐을 거치지 않고 죽어 버린 경우(떨어짐 등): 쓰러진 것과 같게 처리
	local function hookChar(player: Player, ch: Model)
		local hum = ch:WaitForChild("Humanoid", 10) :: Humanoid?
		if hum then
			hum.Died:Connect(function()
				if runs[player] then
					DungeonRun.finish(player, "death")
				end
			end)
		end
	end
	local function hookPlayer(player: Player)
		if player.Character then
			task.spawn(hookChar, player, player.Character)
		end
		player.CharacterAdded:Connect(function(ch)
			hookChar(player, ch)
		end)
	end
	for _, p in Players:GetPlayers() do
		hookPlayer(p)
	end
	Players.PlayerAdded:Connect(hookPlayer)

	-- 1시간이 끝나면 귀환
	task.spawn(function()
		while true do
			task.wait(1)
			local t = now()
			for player, run in runs do
				if t >= run.endsAt then
					DungeonRun.finish(player, "timeout")
				end
			end
		end
	end)
end

return DungeonRun
