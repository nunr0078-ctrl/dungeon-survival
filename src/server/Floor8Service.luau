-- 8층 여명의 땅 (원작 근거·설계 구분은 Config/Floor8.luau 머리말) — 12-03 형태만(지형·효과·부품은 나중에 다시)
--   7층 용의 심처·빙하의 눈 바닥 포탈 → 초원 남쪽 끝 도착 → 초록 동산 → 동산에서 보이는 균열 포탈(늘 하나, 종류 랜덤)
--   균열 클리어 → 9층 / 8층 포탈 중 고르기, 클리어되면 새 균열이 열린다(땅이 흔들림)
--   몬스터 없는 안전지대. 처음 8층에 들어서면 업적 「8층 도달」 영혼력 +50(계정에 한 번)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor8 = require(ReplicatedStorage.Shared.Config.Floor8)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MonsterService = require(script.Parent.MonsterService)
local PlayerData = require(script.Parent.PlayerData)
local DungeonRun = require(script.Parent.DungeonRunService)
local RiftService = require(script.Parent.RiftService)
local AchievementService = require(script.Parent.AchievementService)
local Gen5 = require(script.Parent.Floor5Generator)

local Floor8Service = {}
Floor8Service.land = nil :: any
Floor8Service.onNinth = nil :: ((Player) -> boolean)? -- 9층(별무덤)이 생기면 연결
local part = Gen5.part
local O = Floor8.ORIGIN
local rift: any = nil -- 지금 열려 있는 균열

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

local function glow(parent: Instance, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
	return l
end

local function playersOnField(): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		local r = rootOf(p)
		if r and Floor8.contains(r.Position) then
			table.insert(out, p)
		end
	end
	return out
end

---------------------------------------------------------------- 지형(형태만)
local function build()
	local old = Workspace:FindFirstChild("Floor8")
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "Floor8"
	local terrain = Workspace.Terrain
	local R = Floor8.FIELD_R
	-- 드넓은 초원(가장 작은 필드, 원작) + 우뚝 솟은 초록 동산(원작). 동산은 구의 윗부분
	terrain:FillCylinder(CFrame.new(O + Vector3.new(0, -3, 0)), 6, R + 50, Enum.Material.Grass)
	local h, r = Floor8.HILL.h, Floor8.HILL.r
	local big = (r * r + h * h) / (2 * h)
	terrain:FillBall(O + Vector3.new(0, h - big, 0), big, Enum.Material.Grass)
	-- 가장자리: 낮은 언덕으로 둘러싸 막는다(보이지 않는 벽 + 흙 둔덕)
	for k = 0, 31 do
		local a = k / 32 * math.pi * 2
		local at = O + Vector3.new(math.cos(a) * (R + 30), 0, math.sin(a) * (R + 30))
		terrain:FillBall(at + Vector3.new(0, -6, 0), 22, Enum.Material.Grass)
		part(f, { Name = "Edge", Size = Vector3.new(4, 80, (R + 20) * 2 * math.pi / 32 + 6), CFrame = CFrame.new(at + Vector3.new(0, 30, 0)) * CFrame.Angles(0, -a, 0), Transparency = 1, CanQuery = false })
	end
	-- 도착 비석(7층 포탈로 넘어오는 자리) — 「던전이 끝날 때까지 기다리기」
	local arrive = O + Floor8.ARRIVE
	local s = part(f, { Name = "ArriveStele", Size = Vector3.new(7, 12, 1.6), CFrame = CFrame.new(arrive + Vector3.new(0, 6, 8)), Color = Color3.fromRGB(200, 190, 170), Material = Enum.Material.Limestone })
	local rune = part(f, { Name = "Rune", Size = Vector3.new(4.6, 8, 0.2), CFrame = s.CFrame * CFrame.new(0, 0.4, -0.85), Color = Color3.fromRGB(255, 220, 150), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
	glow(rune, Color3.fromRGB(255, 220, 150), 16, 1)
	DungeonRun.addWaitPrompt(s)
	-- 균열 포탈: 동산에서 보일 만큼 가까이(원작). 갈라진 공간(형태만)
	local at = O + Floor8.RIFT_AT
	part(f, { Name = "RiftBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 18, 18), CFrame = CFrame.new(at + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(70, 60, 80), Material = Enum.Material.Slate })
	local crack = part(f, { Name = "RiftCrack", Size = Vector3.new(1.2, 16, 7), CFrame = CFrame.new(at + Vector3.new(0, 9, 0)) * CFrame.Angles(0, math.rad(20), 0), Color = Color3.fromRGB(170, 120, 255), Material = Enum.Material.Neon, Transparency = 0.15 })
	glow(crack, Color3.fromRGB(170, 120, 255), 30, 2)
	local pr = prompt(crack, "들어가기", "균열", 0.6)
	pr.Triggered:Connect(function(p)
		Floor8Service.enterRift(p)
	end)
	f.Parent = Workspace
	return { folder = f, crack = crack, prompt = pr, start = CFrame.lookAt(arrive + Vector3.new(0, 4, 0), O + Vector3.new(0, 4, 0)) }
end

---------------------------------------------------------------- 균열 순환(원작): 늘 하나 열려 있고, 클리어되면 새로 열린다
local function openRift(typeId: string?)
	rift = RiftService.open(8, typeId)
	local land = Floor8Service.land
	if land then
		land.prompt.ObjectText = "균열 · " .. rift.def.name
		land.prompt.Enabled = true
		land.crack.Color = rift.def.accent
	end
	-- 균열이 열리면 지진이라도 난 듯 땅이 흔들린다(원작)
	for _, p in playersOnField() do
		Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.5, dur = 2.5 })
		Remotes.CombatEvent:FireClient(p, { t = "note", text = "균열이 열렸다" })
	end
	return rift
end
Floor8Service.openRift = openRift

function Floor8Service.enterRift(player: Player): boolean
	if not rift or not rift.alive or rift.cleared then
		notify(player, "균열이 아직 열리지 않았다", "warn")
		return false
	end
	return RiftService.enter(player, rift)
end

-- 클리어된 균열 안에서 고른 포탈
local function toNinth(player: Player)
	if Floor8Service.onNinth and Floor8Service.onNinth(player) then
		return
	end
	DungeonRun.finish(player, "leave")
	local ch = player.Character
	if ch then
		ch:PivotTo(plazaCFrame())
	end
	notify(player, "9층 「별무덤」 준비 중")
end

---------------------------------------------------------------- 들어오기
-- 처음 8층에 들어서면 업적 「8층 도달」 · 영혼력 +50(원작) — 계정에 한 번(12-04: 업적으로 기록)
--   예전(12-03)에 영혼력만 먼저 받은 사람(stats.deep.soul)은 업적 기록만 남기고 보상은 다시 주지 않는다
local function deepBonus(player: Player)
	local d = PlayerData.get(player)
	if not d or d.ach.floor8 then
		return
	end
	if d.stats.deep and d.stats.deep.soul then
		PlayerData.update(player, function(data)
			data.ach.floor8 = os.time()
		end)
		return
	end
	AchievementService.unlock(player, "floor8")
end

function Floor8Service.enter(player: Player): boolean
	local land = Floor8Service.land
	if not land or not player.Character then
		return false
	end
	local ch = player.Character
	pcall(player.RequestStreamAroundAsync, player, land.start.Position, 3)
	ch:PivotTo(land.start)
	Remotes.RunEvent:FireClient(player, { t = "face", look = land.start.LookVector })
	if not DungeonRun.inRun(player) then
		DungeonRun.start(player)
	end
	DungeonRun.setFloor(player, 8, nil)
	deepBonus(player)
	return true
end

function Floor8Service.start()
	Floor8Service.land = build()
	-- 몬스터가 나오지 않는 안전지대(원작)
	table.insert(MonsterService.safeChecks, function(pos: Vector3): boolean
		return Floor8.contains(pos)
	end)
	RiftService.onCleared = function(inst)
		if inst.floor == 8 then
			task.wait(3)
			openRift(nil)
		end
	end
	RiftService.onExit = function(player: Player, choice: string, inst)
		if inst.floor ~= 8 then
			return
		end
		if choice == "NEXT" then
			toNinth(player)
		else
			Floor8Service.enter(player)
		end
	end
	openRift(nil)
	print(string.format("[Floor8] 생성 완료 · 균열 %s", rift and rift.def.name or "?"))
end

return Floor8Service
