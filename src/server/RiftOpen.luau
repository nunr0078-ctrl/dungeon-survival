-- 1~7층 균열 열기·나가기 (12-03 밤, 형태만). 원작 근거·설계 구분은 Config/Rifts.luau 머리말
--   판마다 층(1~7)에 처음 들어설 때 Rifts.CHANCE(3%, 12-03 사용자 확정)로 그 층 균열 하나가 OPEN_DELAY 뒤 플레이어 곁에 열린다.
--   열리면 그 층에 있는 사람 화면이 흔들린다(원작: 지진이라도 난 듯). 한 층에 안 깬 균열은 하나.
--   클리어 포탈: NEXT = 다음 층(1층 균열은 원작에서 마석을 바치는 2층 지역으로) / BACK = 균열이 열렸던 자리로
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Rifts = require(ReplicatedStorage.Shared.Config.Rifts)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RiftService = require(script.Parent.RiftService)
local DungeonRun = require(script.Parent.DungeonRunService)

local RiftOpen = {}
RiftOpen.wanted = nil :: ((Player) -> boolean)?
local S = nil :: any -- 층 서비스들(init에서)
local open: { [number]: any } = {} -- 층 → 지금 열린(안 깬) 균열
local portals: { { inst: any, model: Instance } } = {}

local function rootOf(p: Player): BasePart?
	local ch = p.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function onFloor(floor: number): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("RunFloor") == floor and not RiftService.instanceOf(p) then
			table.insert(out, p)
		end
	end
	return out
end

-- 플레이어 앞 땅 위 한 자리
local function groundNear(p: Player): CFrame?
	local r = rootOf(p)
	if not r then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, q in Players:GetPlayers() do
		if q.Character then
			table.insert(ex, q.Character)
		end
	end
	params.FilterDescendantsInstances = ex
	local look = Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z)
	look = if look.Magnitude > 0.1 then look.Unit else Vector3.new(0, 0, -1)
	for _, d in { 10, 6, 3, 0 } do
		local from = r.Position + look * d + Vector3.new(0, 8, 0)
		local hit = Workspace:Raycast(from, Vector3.new(0, -40, 0), params)
		if hit then
			return CFrame.lookAt(hit.Position, hit.Position - look)
		end
	end
	return CFrame.new(r.Position - Vector3.new(0, 3, 0))
end

local function buildPortal(inst, at: CFrame)
	local m = Instance.new("Model")
	m.Name = "RiftPortal"
	local accent = inst.def.accent
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Shape = Enum.PartType.Cylinder
	base.Size = Vector3.new(0.6, 12, 12)
	base.CFrame = at * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.pi / 2)
	base.Color = Color3.fromRGB(40, 34, 48)
	base.Material = Enum.Material.Slate
	base.Anchored, base.CanCollide = true, false
	base.Parent = m
	local crack = Instance.new("Part")
	crack.Name = "Crack"
	crack.Size = Vector3.new(1, 11, 5)
	crack.CFrame = at * CFrame.new(0, 6, 0) * CFrame.Angles(0, math.rad(20), 0)
	crack.Color = accent
	crack.Material = Enum.Material.Neon
	crack.Transparency = 0.15
	crack.Anchored, crack.CanCollide = true, false
	crack.Parent = m
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = accent, 22, 1.4, false
	l.Parent = crack
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "들어가기"
	pr.ObjectText = "균열 · " .. inst.def.name
	pr.HoldDuration = 0.6
	pr.MaxActivationDistance = 12
	pr.RequiresLineOfSight = false
	pr.Parent = crack
	pr.Triggered:Connect(function(p)
		if inst.alive and not inst.cleared then
			RiftService.enter(p, inst)
		end
	end)
	m.Parent = Workspace:FindFirstChild("Rifts") or Workspace
	table.insert(portals, { inst = inst, model = m })
	return m
end

-- 균열을 연다(층·지역에서 고를 수 있는 게 없거나 이미 열려 있으면 nil)
function RiftOpen.open(floor: number, region: string?, near: Player, typeId: string?)
	local cur = open[floor]
	if cur and cur.alive and not cur.cleared then
		return nil
	end
	typeId = typeId or Rifts.pick(floor, region)
	if not typeId then
		return nil
	end
	local at = groundNear(near)
	if not at then
		return nil
	end
	local inst = RiftService.open(floor, typeId)
	inst.ret = { floor = floor, region = region, cf = at }
	open[floor] = inst
	buildPortal(inst, at)
	for _, p in onFloor(floor) do -- 원작: 균열이 열리면 지진이라도 난 듯 땅이 진동해 흔들리며 포탈이 생긴다
		Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.5, dur = 2.5 })
		Remotes.CombatEvent:FireClient(p, { t = "note", text = "균열이 열렸다" })
	end
	print(string.format("[RiftOpen] %d층 균열 「%s」", floor, inst.def.name))
	return inst
end

-- 개발: 지금 자리에 균열을 열고 바로 들어가기(variant = 변종 수호자 고정)
function RiftOpen.devOpen(player: Player, typeId: string, variant: boolean?)
	local def = Rifts.list[typeId]
	if not def then
		return nil
	end
	local cur = open[def.floor]
	if cur and cur.alive then
		cur.cleared = true -- 앞 균열을 비키게
	end
	local inst = RiftOpen.open(def.floor, def.region, player, typeId)
	if inst then
		inst.forceVariant = variant
		RiftService.enter(player, inst)
	end
	return inst
end

---------------------------------------------------------------- 나가기
local function backTo(player: Player, inst)
	local ret = inst.ret
	if not ret then
		return
	end
	local ok = Workspace:Raycast(ret.cf.Position + Vector3.new(0, 6, 0), Vector3.new(0, -20, 0))
	if ok then
		RiftService.teleport(player, ret.cf * CFrame.new(0, 4, -6))
		DungeonRun.setFloor(player, ret.floor, ret.region)
		return
	end
	-- 돌아갈 자리가 사라졌다(4층 탑을 치웠다 등) → 그 층 처음으로
	local f = ret.floor
	if f == 1 then
		S.Floor1.enter(player)
	elseif f == 2 then
		S.Floor2.enter(player, ret.region or "W")
	elseif f == 3 then
		S.Floor3.enter(player, "N")
	elseif f == 4 then
		S.Floor4.enter(player)
	elseif f == 5 then
		S.Floor5.enter(player)
	elseif f == 7 then
		S.Floor7.enter(player, ret.region)
	end
end

local function nextFloor(player: Player, inst)
	local f = inst.floor
	if f == 1 then
		S.Floor2.enter(player, inst.def.nextDir or "N")
	elseif f == 2 then
		S.Floor3.enter(player, inst.ret and inst.ret.region or "W")
	elseif f == 3 then
		S.Floor4.enter(player)
	elseif f == 4 then
		S.Floor5.enter(player)
	elseif f == 5 then
		S.Floor6.enter(player)
	elseif f == 7 then
		S.Floor8.enter(player)
	end
end

function RiftOpen.init(services)
	S = services
	-- 판마다 층에 처음 들어설 때 한 번 굴린다
	table.insert(DungeonRun.floorListeners, function(player: Player, floor: number, region: string?, run)
		if floor < 1 or floor > 7 or not Rifts.BY_FLOOR[floor] then
			return
		end
		run.riftRolled = run.riftRolled or {}
		if run.riftRolled[floor] then
			return
		end
		run.riftRolled[floor] = true
		-- 12-23 메인 퀘스트 「균열 한 번 들어가기」를 하는 동안만 확률을 올림(RiftOpen.wanted 는 Main 이 넣음)
		local chance = if RiftOpen.wanted and RiftOpen.wanted(player) then math.max(Rifts.CHANCE, Rifts.QUEST_CHANCE) else Rifts.CHANCE
		if math.random() >= chance then
			return
		end
		task.wait(Rifts.OPEN_DELAY)
		if player.Parent and player:GetAttribute("RunFloor") == floor and not RiftService.instanceOf(player) then
			RiftOpen.open(floor, region, player, nil)
		end
	end)
	-- 클리어 포탈: 8·9층 훅 앞에 붙인다
	local prevExit = RiftService.onExit
	RiftService.onExit = function(player: Player, choice: string, inst)
		if (inst.floor or 99) > 7 then
			if prevExit then
				prevExit(player, choice, inst)
			end
			return
		end
		if choice == "NEXT" then
			nextFloor(player, inst)
		else
			backTo(player, inst)
		end
	end
	task.spawn(function()
		while true do
			task.wait(1)
			for i = #portals, 1, -1 do
				local pt = portals[i]
				if not pt.inst.alive or pt.inst.cleared then
					pt.model:Destroy()
					table.remove(portals, i)
				end
			end
			for f, inst in open do
				if not inst.alive then
					open[f] = nil
				end
			end
		end
	end)
end

return RiftOpen
