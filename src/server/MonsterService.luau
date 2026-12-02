-- 몬스터: 생김새·무리·AI(원작 1층 네 종의 행동)·동굴 길찾기·상태 이상·사망 연출·보상
-- 서버가 전부 처리한다. 체력은 rec.hp 가 원본이고 Humanoid.Health 는 표시용.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local UITheme = require(ReplicatedStorage.Shared.Config.UITheme)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local QuestService = require(script.Parent.QuestService)

local MonsterService = {}
MonsterService.active = {} :: { [Model]: any }

-- 다른 서비스가 연결해 주는 함수들 (서로 require 하면 순환이라서)
MonsterService.damagePlayer = nil :: ((Player, number, Vector3, any?) -> ())? -- 4번째: { source = rec } (반사·패링용)
MonsterService.statusPlayer = nil :: ((Player, any) -> ())? -- {poison={dps,dur}, root=초, slow={mult,dur}}
MonsterService.onDamaged = nil :: ((Player?, any, number, boolean) -> ())?
MonsterService.isHidden = nil :: ((Player) -> boolean)? -- 연막 등
MonsterService.nav = nil :: any -- 동굴(cave): nextPoint / isSafe
MonsterService.activeRange = 150
-- 처치 알림을 받는 함수들: fn(rec, damagers, topPlayer) — 정수·마석 드롭, 업적 등
MonsterService.killListeners = {} :: { (any, { [Player]: number }, Player?) -> () }
MonsterService.onDummyHit = nil :: ((Player, any, number) -> ())? -- 훈련장 허수아비를 쳤을 때

local folder: Folder

local LOS_PARAMS = RaycastParams.new()
LOS_PARAMS.FilterType = Enum.RaycastFilterType.Include
LOS_PARAMS.FilterDescendantsInstances = { Workspace.Terrain }

local function hasLOS(a: Vector3, b: Vector3): boolean
	local dir = b - a
	if dir.Magnitude < 1 then
		return true
	end
	return Workspace:Raycast(a, dir, LOS_PARAMS) == nil
end

local function flatDist(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function playerParts(player: Player)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hum and root and hum.Health > 0 then
		return hum, root
	end
	return nil, nil
end

local function pushRoot(root: BasePart, velocity: Vector3, duration: number)
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	lv.MaxAxesForce = Vector3.new(1e6, 0, 1e6)
	lv.VectorVelocity = Vector3.new(velocity.X, 0, velocity.Z)
	lv.Parent = root
	task.delay(duration, function()
		lv:Destroy()
		att:Destroy()
	end)
end

---------------------------------------------------------------- 생김새
local function buildModel(def, cf: CFrame)
	local s = def.scale
	local model = Instance.new("Model")
	model.Name = def.name

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1) * s
	root.Transparency = 1
	root.CanCollide = true
	root.CFrame = cf
	root.Parent = model
	model.PrimaryPart = root

	local visual = {}
	local function piece(name: string, size: Vector3, offset: CFrame, color: Color3, opts: { [string]: any }?)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size * s
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		for k, v in opts or {} do
			pcall(function()
				(p :: any)[k] = v
			end)
		end
		p.CFrame = cf * CFrame.new(offset.Position * s) * offset.Rotation
		p.Parent = model
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = p
		w.Parent = p
		table.insert(visual, p)
		return p
	end
	local ball = { Shape = Enum.PartType.Ball }
	local neonEye = { Shape = Enum.PartType.Ball, Material = Enum.Material.Neon }
	local c = def.color
	local dark = c:Lerp(Color3.new(0, 0, 0), 0.35)

	local kind0 = def.kind
	if kind0 == "goblin" or kind0 == "goblin_sword" or kind0 == "goblin_archer" or kind0 == "hobgoblin" then
		-- 1m도 안 되는 작은 고블린, 큰 머리와 뾰족한 귀 (홉고블린은 크기만 키움: scale)
		piece("Body", Vector3.new(1.6, 1.8, 1.1), CFrame.new(0, -0.1, 0), c)
		piece("Head", Vector3.new(1.5, 1.5, 1.5), CFrame.new(0, 1.55, -0.1), c, ball)
		piece("EarL", Vector3.new(0.2, 0.5, 1.1), CFrame.new(-0.85, 1.75, 0) * CFrame.Angles(0, 0, 0.9), c)
		piece("EarR", Vector3.new(0.2, 0.5, 1.1), CFrame.new(0.85, 1.75, 0) * CFrame.Angles(0, 0, -0.9), c)
		piece("EyeL", Vector3.new(0.28, 0.28, 0.2), CFrame.new(-0.32, 1.65, -0.75), Color3.fromRGB(255, 210, 60), neonEye)
		piece("EyeR", Vector3.new(0.28, 0.28, 0.2), CFrame.new(0.32, 1.65, -0.75), Color3.fromRGB(255, 210, 60), neonEye)
		piece("Rag", Vector3.new(1.7, 0.7, 1.2), CFrame.new(0, -0.8, 0), Color3.fromRGB(92, 70, 50))
		piece("LegL", Vector3.new(0.5, 0.9, 0.5), CFrame.new(-0.4, -1.45, 0), dark)
		piece("LegR", Vector3.new(0.5, 0.9, 0.5), CFrame.new(0.4, -1.45, 0), dark)
		local metal = { Material = Enum.Material.Metal }
		if kind0 == "goblin_sword" then
			-- 60cm쯤 되는 시미터: 고블린 키에 비하면 긴 칼, 끝이 휜다
			piece("Blade", Vector3.new(0.12, 0.35, 2.4), CFrame.new(1.05, -0.1, -1.3), Color3.fromRGB(170, 176, 170), metal)
			piece("Tip", Vector3.new(0.12, 0.3, 0.8), CFrame.new(1.05, 0.12, -2.75) * CFrame.Angles(0.45, 0, 0), Color3.fromRGB(170, 176, 170), metal)
			piece("Hilt", Vector3.new(0.2, 0.2, 0.5), CFrame.new(1.05, -0.1, 0.1), Color3.fromRGB(70, 50, 36))
		elseif kind0 == "goblin_archer" then
			-- 하프처럼 생긴 작은 나무 활
			local wood = { Material = Enum.Material.Wood }
			piece("BowArm", Vector3.new(0.18, 1.7, 0.18), CFrame.new(-1.0, 0.1, -0.5) * CFrame.Angles(0, 0, 0.12), Color3.fromRGB(110, 78, 46), wood)
			piece("BowTop", Vector3.new(0.18, 0.18, 0.7), CFrame.new(-1.08, 0.95, -0.25), Color3.fromRGB(110, 78, 46), wood)
			piece("String", Vector3.new(0.05, 1.6, 0.05), CFrame.new(-1.0, 0.1, -0.05), Color3.fromRGB(210, 200, 170))
		elseif kind0 == "hobgoblin" then
			-- 큰 양날 도끼(고블린의 작은 양날 손도끼를 키운 것)
			piece("Haft", Vector3.new(0.22, 0.22, 2.6), CFrame.new(1.05, -0.1, -1.1), Color3.fromRGB(92, 66, 44), { Material = Enum.Material.Wood })
			piece("BladeL", Vector3.new(0.12, 1.1, 0.7), CFrame.new(1.05, 0.35, -2.2), Color3.fromRGB(120, 124, 120), metal)
			piece("BladeR", Vector3.new(0.12, 1.1, 0.7), CFrame.new(1.05, -0.55, -2.2), Color3.fromRGB(120, 124, 120), metal)
		else
			piece("Dagger", Vector3.new(0.15, 0.15, 1.3), CFrame.new(1.0, -0.1, -0.7), Color3.fromRGB(150, 160, 150), metal)
		end
	elseif def.kind == "ghoul" or def.look == "ghoul" then
		-- 사람 체형인데 네 발로 기어 다닌다: 썩은 피부, 텅 빈 눈두덩, 긴 손톱
		piece("Body", Vector3.new(2.0, 1.4, 4.0), CFrame.new(0, 0.1, 0.2) * CFrame.Angles(0.12, 0, 0), c)
		piece("Spine", Vector3.new(0.5, 0.4, 3.4), CFrame.new(0, 0.85, 0.3), dark)
		piece("Head", Vector3.new(1.5, 1.5, 1.5), CFrame.new(0, 0.55, -2.4), c, ball)
		piece("SocketL", Vector3.new(0.4, 0.4, 0.2), CFrame.new(-0.32, 0.7, -3.1), Color3.fromRGB(10, 8, 10), ball)
		piece("SocketR", Vector3.new(0.4, 0.4, 0.2), CFrame.new(0.32, 0.7, -3.1), Color3.fromRGB(10, 8, 10), ball)
		piece("Jaw", Vector3.new(0.9, 0.3, 0.6), CFrame.new(0, 0.05, -2.9), dark)
		for _, side in { -1, 1 } do
			piece("Arm", Vector3.new(0.5, 2.2, 0.5), CFrame.new(0.85 * side, -1.0, -1.4) * CFrame.Angles(0.25, 0, 0), c)
			piece("Leg", Vector3.new(0.55, 2.0, 0.55), CFrame.new(0.85 * side, -1.1, 1.6) * CFrame.Angles(-0.2, 0, 0), dark)
			for n = -1, 1 do
				piece("Claw", Vector3.new(0.12, 0.12, 0.9), CFrame.new(0.85 * side + 0.15 * n, -2.05, -2.0), Color3.fromRGB(225, 220, 200))
			end
		end
	elseif def.kind == "gnome" then
		-- 진흙 인형: 울퉁불퉁한 덩어리
		local mud = { Shape = Enum.PartType.Ball, Material = Enum.Material.Mud }
		piece("Body", Vector3.new(2.8, 2.8, 2.8), CFrame.new(0, 0, 0), c, mud)
		piece("Belly", Vector3.new(1.6, 1.6, 1.6), CFrame.new(0.3, -0.6, -0.9), c:Lerp(Color3.new(1, 1, 1), 0.06), mud)
		piece("Head", Vector3.new(1.9, 1.9, 1.9), CFrame.new(0, 1.9, -0.1), c, mud)
		piece("ArmL", Vector3.new(1.2, 1.2, 1.2), CFrame.new(-1.7, 0.1, -0.2), dark, mud)
		piece("ArmR", Vector3.new(1.2, 1.2, 1.2), CFrame.new(1.7, 0.1, -0.2), dark, mud)
		piece("FootL", Vector3.new(1, 0.8, 1.2), CFrame.new(-0.7, -1.5, 0), dark, { Material = Enum.Material.Mud })
		piece("FootR", Vector3.new(1, 0.8, 1.2), CFrame.new(0.7, -1.5, 0), dark, { Material = Enum.Material.Mud })
		piece("EyeL", Vector3.new(0.3, 0.3, 0.2), CFrame.new(-0.35, 2.05, -0.95), Color3.fromRGB(20, 14, 10), ball)
		piece("EyeR", Vector3.new(0.3, 0.3, 0.2), CFrame.new(0.35, 2.05, -0.95), Color3.fromRGB(20, 14, 10), ball)
	elseif def.look == "skeleton" then
		-- 스켈레톤: 앙상한 뼈 몸, 갈비뼈 사이에 희미한 핵(원작: 핵이 갈비뼈 사이)
		local bone = { Material = Enum.Material.SmoothPlastic }
		piece("Body", Vector3.new(1.3, 1.6, 0.7), CFrame.new(0, 0.2, 0), c, bone)
		for k = 0, 2 do
			piece("Rib", Vector3.new(1.5, 0.18, 0.8), CFrame.new(0, 0.6 - k * 0.4, 0), c, bone)
		end
		piece("Core", Vector3.new(0.35, 0.35, 0.35), CFrame.new(0, 0.2, -0.1), Color3.fromRGB(120, 200, 230), neonEye)
		piece("Head", Vector3.new(1.0, 1.1, 1.0), CFrame.new(0, 1.65, 0), c, ball)
		piece("EyeL", Vector3.new(0.22, 0.22, 0.1), CFrame.new(-0.22, 1.7, -0.48), Color3.fromRGB(120, 200, 230), neonEye)
		piece("EyeR", Vector3.new(0.22, 0.22, 0.1), CFrame.new(0.22, 1.7, -0.48), Color3.fromRGB(120, 200, 230), neonEye)
		for _, side in { -1, 1 } do
			piece("Arm", Vector3.new(0.25, 1.6, 0.25), CFrame.new(0.85 * side, 0, 0), c, bone)
			piece("Leg", Vector3.new(0.28, 1.5, 0.28), CFrame.new(0.35 * side, -1.3, 0), c, bone)
		end
		local metal = { Material = Enum.Material.Metal }
		if def.gear == "sword" then
			piece("Blade", Vector3.new(0.15, 0.3, 2.2), CFrame.new(0.95, -0.7, -1.0), Color3.fromRGB(130, 130, 124), metal)
			piece("Shield", Vector3.new(0.2, 1.6, 1.2), CFrame.new(-1.0, 0, -0.3), Color3.fromRGB(80, 66, 52), { Material = Enum.Material.Wood })
		elseif def.gear == "bow" then
			piece("Bow", Vector3.new(0.15, 2.0, 0.15), CFrame.new(-0.95, 0, -0.5), Color3.fromRGB(96, 72, 48), { Material = Enum.Material.Wood })
		elseif def.gear == "staff" then
			piece("Staff", Vector3.new(0.18, 3.0, 0.18), CFrame.new(0.95, 0.4, -0.3), Color3.fromRGB(70, 56, 46), { Material = Enum.Material.Wood })
			piece("Gem", Vector3.new(0.4, 0.4, 0.4), CFrame.new(0.95, 2.0, -0.3), def.bolt or Color3.fromRGB(150, 120, 230), neonEye)
		else
			piece("Blade", Vector3.new(0.12, 0.2, 1.4), CFrame.new(0.95, -0.7, -0.6), Color3.fromRGB(120, 116, 108), metal)
		end
	elseif def.look == "banshee" then
		-- 밴시: 기괴한 얼굴 윤곽만 남은 원령(원작). 떠 있는 반투명 몸
		local ghost = { Material = Enum.Material.SmoothPlastic, Transparency = 0.45 }
		piece("Body", Vector3.new(1.8, 2.8, 1.4), CFrame.new(0, 1.2, 0), c, ghost)
		piece("Robe", Vector3.new(2.4, 1.6, 1.8), CFrame.new(0, -0.2, 0), c:Lerp(Color3.new(0, 0, 0), 0.3), ghost)
		piece("Head", Vector3.new(1.5, 1.7, 1.4), CFrame.new(0, 3.2, 0), c, { Shape = Enum.PartType.Ball, Material = Enum.Material.SmoothPlastic, Transparency = 0.35 })
		piece("EyeL", Vector3.new(0.3, 0.45, 0.1), CFrame.new(-0.3, 3.35, -0.66), Color3.fromRGB(10, 10, 14))
		piece("EyeR", Vector3.new(0.3, 0.45, 0.1), CFrame.new(0.3, 3.35, -0.66), Color3.fromRGB(10, 10, 14))
		piece("Mouth", Vector3.new(0.35, 0.7, 0.1), CFrame.new(0, 2.75, -0.62), Color3.fromRGB(10, 10, 14))
		for _, side in { -1, 1 } do
			piece("Arm", Vector3.new(0.35, 2.2, 0.35), CFrame.new(1.1 * side, 1.0, -0.4) * CFrame.Angles(0.5, 0, 0.2 * side), c, ghost)
		end
	elseif def.look == "rat" then
		-- 해골쥐: 뼈만 남은 쥐
		piece("Body", Vector3.new(1.0, 0.8, 1.8), CFrame.new(0, -0.4, 0), c, ball)
		piece("Head", Vector3.new(0.7, 0.6, 0.9), CFrame.new(0, -0.3, -1.1), c, ball)
		piece("EyeL", Vector3.new(0.12, 0.12, 0.08), CFrame.new(-0.15, -0.2, -1.5), Color3.fromRGB(10, 10, 10))
		piece("EyeR", Vector3.new(0.12, 0.12, 0.08), CFrame.new(0.15, -0.2, -1.5), Color3.fromRGB(10, 10, 10))
		piece("Tail", Vector3.new(0.1, 0.1, 1.6), CFrame.new(0, -0.5, 1.6), c)
	elseif def.look == "deathfiend" then
		-- 데스핀드: 3m 넘는 인간형 언데드, 한 팔은 칼, 한 팔은 뼈와 근육으로 된 방패(원작)
		piece("Body", Vector3.new(2.6, 2.8, 1.6), CFrame.new(0, 0.4, 0), c)
		piece("Ribs", Vector3.new(2.2, 1.2, 0.3), CFrame.new(0, 0.6, -0.85), Color3.fromRGB(200, 190, 170))
		piece("Head", Vector3.new(1.3, 1.4, 1.3), CFrame.new(0, 2.5, -0.1), Color3.fromRGB(196, 186, 166), ball)
		piece("EyeL", Vector3.new(0.25, 0.25, 0.1), CFrame.new(-0.28, 2.6, -0.68), Color3.fromRGB(220, 60, 50), neonEye)
		piece("EyeR", Vector3.new(0.25, 0.25, 0.1), CFrame.new(0.28, 2.6, -0.68), Color3.fromRGB(220, 60, 50), neonEye)
		piece("SwordArm", Vector3.new(0.6, 2.2, 0.6), CFrame.new(1.6, 0.2, -0.2), c)
		piece("Blade", Vector3.new(0.18, 0.5, 3.2), CFrame.new(1.6, -1.0, -1.6), Color3.fromRGB(176, 168, 150), { Material = Enum.Material.SmoothPlastic })
		piece("ShieldArm", Vector3.new(0.6, 2.2, 0.6), CFrame.new(-1.6, 0.2, -0.2), c)
		piece("Shield", Vector3.new(0.4, 2.6, 2.0), CFrame.new(-1.75, 0.1, -0.8), Color3.fromRGB(150, 96, 90), { Material = Enum.Material.SmoothPlastic })
		for _, side in { -1, 1 } do
			piece("Leg", Vector3.new(0.8, 1.6, 0.8), CFrame.new(0.65 * side, -1.6, 0), dark)
		end
	elseif def.look == "chimera" then
		-- 키메라 울프: 근육이 울퉁불퉁한 늑대에 머리 셋, 뱀 꼬리(원작 묘사·웹툰)
		piece("Body", Vector3.new(2.4, 2.0, 4.6), CFrame.new(0, 0.4, 0), c)
		for k = -1, 1 do
			piece("Head", Vector3.new(1.1, 1.0, 1.4), CFrame.new(0.95 * k, 1.0 - math.abs(k) * 0.15, -2.6 + math.abs(k) * 0.3), c)
			piece("Snout", Vector3.new(0.6, 0.5, 0.8), CFrame.new(0.95 * k, 0.8, -3.5 + math.abs(k) * 0.3), dark)
			piece("Eye", Vector3.new(0.4, 0.15, 0.1), CFrame.new(0.95 * k, 1.2, -3.32 + math.abs(k) * 0.3), Color3.fromRGB(255, 120, 50), neonEye)
		end
		for k = -1, 1, 2 do
			piece("Snake", Vector3.new(0.3, 0.3, 2.4), CFrame.new(0.4 * k, 0.9, 3.2) * CFrame.Angles(0.4, 0.3 * k, 0), Color3.fromRGB(70, 96, 60))
		end
		for _, side in { -1, 1 } do
			piece("LegF", Vector3.new(0.8, 1.6, 0.8), CFrame.new(0.9 * side, -1.1, -1.5), dark)
			piece("LegB", Vector3.new(0.8, 1.6, 0.8), CFrame.new(0.9 * side, -1.1, 1.5), dark)
		end
	elseif def.look == "dullahan" then
		-- 듀라한: 머리 없는 갑옷 기사, 옆구리에 투구(머리)를 끼고 있다
		local plate = { Material = Enum.Material.Metal }
		piece("Body", Vector3.new(2.2, 2.4, 1.4), CFrame.new(0, 0.3, 0), c, plate)
		piece("Neck", Vector3.new(0.9, 0.3, 0.9), CFrame.new(0, 1.6, 0), Color3.fromRGB(120, 200, 230), neonEye)
		piece("Helm", Vector3.new(1.1, 1.2, 1.1), CFrame.new(-1.4, 0.2, -0.3), c, plate)
		piece("Visor", Vector3.new(0.8, 0.15, 0.1), CFrame.new(-1.4, 0.3, -0.86), Color3.fromRGB(120, 200, 230), neonEye)
		piece("Arm", Vector3.new(0.6, 2.0, 0.6), CFrame.new(1.4, 0.1, 0), c, plate)
		piece("Blade", Vector3.new(0.2, 0.4, 3.6), CFrame.new(1.4, -0.9, -1.8), Color3.fromRGB(150, 150, 160), plate)
		piece("Cape", Vector3.new(2.0, 2.6, 0.2), CFrame.new(0, 0, 0.8), Color3.fromRGB(70, 20, 24), { Material = Enum.Material.Fabric })
		for _, side in { -1, 1 } do
			piece("Leg", Vector3.new(0.75, 1.4, 0.75), CFrame.new(0.55 * side, -1.5, 0), c, plate)
		end
	elseif def.look == "mole" then
		-- 벽두더지(설계): 절벽 굴에 사는 큰 두더지. 길쭉한 몸, 분홍 주둥이, 굴 파는 큰 앞발톱
		piece("Body", Vector3.new(2.4, 1.7, 3.2), CFrame.new(0, -0.2, 0), c, ball)
		piece("Head", Vector3.new(1.5, 1.3, 1.6), CFrame.new(0, 0, -1.7), c, ball)
		piece("Snout", Vector3.new(0.6, 0.5, 0.9), CFrame.new(0, -0.1, -2.6), Color3.fromRGB(200, 140, 140), ball)
		piece("EyeL", Vector3.new(0.18, 0.18, 0.1), CFrame.new(-0.35, 0.25, -2.35), Color3.fromRGB(10, 8, 8), ball)
		piece("EyeR", Vector3.new(0.18, 0.18, 0.1), CFrame.new(0.35, 0.25, -2.35), Color3.fromRGB(10, 8, 8), ball)
		for _, side in { -1, 1 } do
			piece("Paw", Vector3.new(0.9, 0.35, 0.8), CFrame.new(0.95 * side, -0.85, -1.4), dark)
			for k = -1, 1 do
				piece("Claw", Vector3.new(0.12, 0.12, 0.7), CFrame.new(0.95 * side + 0.25 * k, -0.9, -2.0), Color3.fromRGB(226, 214, 190))
			end
			piece("Leg", Vector3.new(0.6, 0.5, 0.7), CFrame.new(0.8 * side, -0.9, 1.0), dark)
		end
	elseif def.look == "bear" then
		-- 반달바위곰(설계): 바위처럼 단단한 등판, 가슴에 흰 반달 무늬
		piece("Body", Vector3.new(3.2, 2.6, 4.6), CFrame.new(0, 0.3, 0.2), c)
		piece("Head", Vector3.new(2.0, 1.8, 2.0), CFrame.new(0, 1.1, -2.7), c)
		piece("Snout", Vector3.new(1.0, 0.8, 1.0), CFrame.new(0, 0.8, -3.9), dark)
		piece("Nose", Vector3.new(0.4, 0.3, 0.2), CFrame.new(0, 1.0, -4.45), Color3.fromRGB(20, 16, 14))
		piece("EarL", Vector3.new(0.5, 0.5, 0.3), CFrame.new(-0.75, 2.1, -2.6), c, ball)
		piece("EarR", Vector3.new(0.5, 0.5, 0.3), CFrame.new(0.75, 2.1, -2.6), c, ball)
		piece("EyeL", Vector3.new(0.22, 0.22, 0.12), CFrame.new(-0.5, 1.4, -3.7), Color3.fromRGB(230, 170, 60), neonEye)
		piece("EyeR", Vector3.new(0.22, 0.22, 0.12), CFrame.new(0.5, 1.4, -3.7), Color3.fromRGB(230, 170, 60), neonEye)
		piece("Moon", Vector3.new(2.0, 0.35, 0.12), CFrame.new(0, 0.2, -2.12) * CFrame.Angles(0, 0, 0), Color3.fromRGB(232, 226, 212), { Material = Enum.Material.SmoothPlastic })
		for k = -1, 1 do
			piece("Plate", Vector3.new(2.2, 0.6, 1.3), CFrame.new(0, 1.75, 0.2 + k * 1.4) * CFrame.Angles(0, 0, 0.08 * k), Color3.fromRGB(104, 100, 96), { Material = Enum.Material.Slate })
		end
		for _, side in { -1, 1 } do
			piece("LegF", Vector3.new(0.9, 1.6, 0.9), CFrame.new(1.1 * side, -1.4, -1.4), dark)
			piece("LegB", Vector3.new(0.9, 1.6, 0.9), CFrame.new(1.1 * side, -1.4, 1.6), dark)
		end
	elseif def.look == "vulkar" then
		-- 불카르(설계: 원작에 생김새 없음): 협곡 짐승 시체를 뜯는 대머리 맹금, 위에서 덮쳐 든다
		piece("Body", Vector3.new(2.0, 1.8, 2.6), CFrame.new(0, 0.4, 0.2), c, ball)
		piece("Neck", Vector3.new(0.45, 1.3, 0.45), CFrame.new(0, 1.3, -1.0) * CFrame.Angles(-0.5, 0, 0), Color3.fromRGB(190, 120, 110))
		piece("Head", Vector3.new(0.8, 0.8, 0.9), CFrame.new(0, 1.95, -1.45), Color3.fromRGB(176, 92, 84), ball)
		piece("Beak", Vector3.new(0.3, 0.35, 0.7), CFrame.new(0, 1.85, -2.0) * CFrame.Angles(0.35, 0, 0), Color3.fromRGB(220, 190, 90))
		piece("EyeL", Vector3.new(0.14, 0.14, 0.1), CFrame.new(-0.25, 2.05, -1.8), Color3.fromRGB(255, 200, 60), neonEye)
		piece("EyeR", Vector3.new(0.14, 0.14, 0.1), CFrame.new(0.25, 2.05, -1.8), Color3.fromRGB(255, 200, 60), neonEye)
		piece("WingL", Vector3.new(3.4, 0.2, 1.7), CFrame.new(-2.2, 0.9, 0.2) * CFrame.Angles(0, 0, 0.35), dark)
		piece("WingR", Vector3.new(3.4, 0.2, 1.7), CFrame.new(2.2, 0.9, 0.2) * CFrame.Angles(0, 0, -0.35), dark)
		piece("Tail", Vector3.new(1.2, 0.2, 1.2), CFrame.new(0, 0.4, 1.7), dark)
		piece("LegL", Vector3.new(0.25, 1.2, 0.25), CFrame.new(-0.45, -0.8, 0.2), Color3.fromRGB(190, 170, 120))
		piece("LegR", Vector3.new(0.25, 1.2, 0.25), CFrame.new(0.45, -0.8, 0.2), Color3.fromRGB(190, 170, 120))
	elseif def.look == "tiger" then
		-- 샤벨타이거: 긴 송곳니 두 개, 줄무늬
		piece("Body", Vector3.new(2.0, 1.8, 4.8), CFrame.new(0, 0.3, 0), c)
		piece("Head", Vector3.new(1.6, 1.4, 1.6), CFrame.new(0, 0.9, -2.9), c)
		piece("Muzzle", Vector3.new(0.9, 0.6, 0.6), CFrame.new(0, 0.55, -3.8), Color3.fromRGB(226, 214, 190))
		piece("FangL", Vector3.new(0.16, 1.1, 0.16), CFrame.new(-0.25, -0.15, -3.9), Color3.fromRGB(240, 236, 220))
		piece("FangR", Vector3.new(0.16, 1.1, 0.16), CFrame.new(0.25, -0.15, -3.9), Color3.fromRGB(240, 236, 220))
		piece("EarL", Vector3.new(0.35, 0.45, 0.25), CFrame.new(-0.55, 1.75, -2.7), c)
		piece("EarR", Vector3.new(0.35, 0.45, 0.25), CFrame.new(0.55, 1.75, -2.7), c)
		piece("EyeL", Vector3.new(0.22, 0.2, 0.12), CFrame.new(-0.42, 1.1, -3.7), Color3.fromRGB(150, 230, 120), neonEye)
		piece("EyeR", Vector3.new(0.22, 0.2, 0.12), CFrame.new(0.42, 1.1, -3.7), Color3.fromRGB(150, 230, 120), neonEye)
		for k = -1, 2 do
			piece("Stripe", Vector3.new(2.05, 0.25, 0.35), CFrame.new(0, 0.9, -1.2 + k * 1.0), Color3.fromRGB(40, 30, 24))
		end
		piece("Tail", Vector3.new(0.35, 0.35, 2.2), CFrame.new(0, 0.6, 3.4) * CFrame.Angles(0.35, 0, 0), c)
		for _, side in { -1, 1 } do
			piece("LegF", Vector3.new(0.6, 1.5, 0.6), CFrame.new(0.7 * side, -1.1, -1.6), c)
			piece("LegB", Vector3.new(0.6, 1.5, 0.6), CFrame.new(0.7 * side, -1.1, 1.6), c)
		end
	elseif def.look == "werewolf" then
		-- 웨어울프: 두 발로 선 늑대 인간, 긴 팔과 발톱
		piece("Body", Vector3.new(2.2, 2.4, 1.4), CFrame.new(0, 0.1, 0), c)
		piece("Chest", Vector3.new(1.8, 1.0, 0.3), CFrame.new(0, 0.5, -0.75), c:Lerp(Color3.new(1, 1, 1), 0.12))
		piece("Head", Vector3.new(1.3, 1.2, 1.4), CFrame.new(0, 1.85, -0.2), c)
		piece("Snout", Vector3.new(0.6, 0.55, 1.0), CFrame.new(0, 1.65, -1.25), dark)
		piece("EarL", Vector3.new(0.3, 0.6, 0.25), CFrame.new(-0.45, 2.6, -0.1), dark)
		piece("EarR", Vector3.new(0.3, 0.6, 0.25), CFrame.new(0.45, 2.6, -0.1), dark)
		piece("EyeL", Vector3.new(0.2, 0.18, 0.1), CFrame.new(-0.35, 2.0, -0.92), Color3.fromRGB(255, 200, 60), neonEye)
		piece("EyeR", Vector3.new(0.2, 0.18, 0.1), CFrame.new(0.35, 2.0, -0.92), Color3.fromRGB(255, 200, 60), neonEye)
		for _, side in { -1, 1 } do
			piece("Arm", Vector3.new(0.55, 2.1, 0.55), CFrame.new(1.4 * side, -0.2, -0.3) * CFrame.Angles(0.25, 0, 0), c)
			for k = -1, 1 do
				piece("Claw", Vector3.new(0.1, 0.1, 0.6), CFrame.new(1.4 * side + 0.15 * k, -1.25, -0.9), Color3.fromRGB(226, 220, 200))
			end
			piece("Leg", Vector3.new(0.7, 1.2, 0.8), CFrame.new(0.55 * side, -1.5, 0.1), dark)
		end
	elseif def.look == "kobold" then
		-- 코볼트(설계): 사람 허리춤만 한 개머리 소인, 짧은 창. 방패병은 둥근 나무 방패
		piece("Body", Vector3.new(1.4, 1.7, 1.0), CFrame.new(0, 0, 0), c)
		piece("Head", Vector3.new(1.1, 1.0, 1.2), CFrame.new(0, 1.35, -0.1), c)
		piece("Snout", Vector3.new(0.6, 0.5, 0.8), CFrame.new(0, 1.2, -0.95), dark)
		piece("Nose", Vector3.new(0.22, 0.18, 0.12), CFrame.new(0, 1.35, -1.36), Color3.fromRGB(20, 16, 14))
		piece("EarL", Vector3.new(0.25, 0.6, 0.3), CFrame.new(-0.42, 1.95, 0) * CFrame.Angles(0, 0, 0.35), dark)
		piece("EarR", Vector3.new(0.25, 0.6, 0.3), CFrame.new(0.42, 1.95, 0) * CFrame.Angles(0, 0, -0.35), dark)
		piece("EyeL", Vector3.new(0.2, 0.2, 0.12), CFrame.new(-0.28, 1.5, -0.66), Color3.fromRGB(240, 170, 60), neonEye)
		piece("EyeR", Vector3.new(0.2, 0.2, 0.12), CFrame.new(0.28, 1.5, -0.66), Color3.fromRGB(240, 170, 60), neonEye)
		piece("Belt", Vector3.new(1.5, 0.4, 1.1), CFrame.new(0, -0.6, 0), Color3.fromRGB(70, 54, 40))
		for _, side in { -1, 1 } do
			piece("Leg", Vector3.new(0.45, 1.0, 0.5), CFrame.new(0.35 * side, -1.3, 0), dark)
		end
		piece("Tail", Vector3.new(0.3, 0.3, 1.2), CFrame.new(0, -0.5, 0.9) * CFrame.Angles(0.6, 0, 0), dark)
		piece("Shaft", Vector3.new(0.14, 0.14, 3.6), CFrame.new(0.85, -0.1, -0.9), Color3.fromRGB(110, 84, 56), { Material = Enum.Material.Wood })
		piece("Tip", Vector3.new(0.22, 0.22, 0.6), CFrame.new(0.85, -0.1, -2.9), Color3.fromRGB(150, 150, 146), { Material = Enum.Material.Metal })
		if def.gear == "shield" then
			piece("Shield", Vector3.new(1.7, 1.9, 0.25), CFrame.new(-0.55, 0.1, -0.75), Color3.fromRGB(104, 76, 50), { Material = Enum.Material.Wood })
			piece("Boss", Vector3.new(0.5, 0.5, 0.5), CFrame.new(-0.55, 0.1, -0.92), Color3.fromRGB(140, 136, 128), { Shape = Enum.PartType.Ball, Material = Enum.Material.Metal })
		end
	elseif def.look == "golem" then
		-- 스톤골렘(설계): 돌덩이를 쌓은 거인, 가슴 틈으로 내핵(원작: 떨구는 내핵)이 빛난다
		local rock = { Material = Enum.Material.Slate }
		piece("Body", Vector3.new(2.8, 2.6, 1.8), CFrame.new(0, 0.4, 0), c, rock)
		piece("Core", Vector3.new(0.6, 0.6, 0.3), CFrame.new(0, 0.6, -0.92), Color3.fromRGB(255, 150, 60), neonEye)
		piece("Head", Vector3.new(1.2, 1.0, 1.1), CFrame.new(0, 2.15, -0.2), c:Lerp(Color3.new(0, 0, 0), 0.1), rock)
		piece("EyeL", Vector3.new(0.22, 0.12, 0.1), CFrame.new(-0.25, 2.2, -0.76), Color3.fromRGB(255, 160, 70), neonEye)
		piece("EyeR", Vector3.new(0.22, 0.12, 0.1), CFrame.new(0.25, 2.2, -0.76), Color3.fromRGB(255, 160, 70), neonEye)
		for _, side in { -1, 1 } do
			piece("Shoulder", Vector3.new(1.2, 1.1, 1.3), CFrame.new(1.75 * side, 1.2, 0), dark, rock)
			piece("Arm", Vector3.new(1.0, 2.4, 1.0), CFrame.new(1.85 * side, -0.4, -0.1), c, rock)
			piece("Fist", Vector3.new(1.3, 1.1, 1.3), CFrame.new(1.85 * side, -1.9, -0.2), dark, rock)
			piece("Leg", Vector3.new(1.0, 1.6, 1.1), CFrame.new(0.75 * side, -1.6, 0), dark, rock)
		end
	elseif def.look == "megalith" then
		-- 거석병(설계): 넓적한 돌판 몸에 선돌을 몽둥이처럼 든 돌 병사
		local rock = { Material = Enum.Material.Basalt }
		piece("Body", Vector3.new(2.2, 3.2, 1.2), CFrame.new(0, 0.5, 0), c, rock)
		piece("Head", Vector3.new(1.0, 1.2, 0.9), CFrame.new(0, 2.6, -0.05), dark, rock)
		piece("Eye", Vector3.new(0.7, 0.14, 0.1), CFrame.new(0, 2.7, -0.52), Color3.fromRGB(140, 210, 230), neonEye)
		piece("ArmL", Vector3.new(0.8, 2.6, 0.8), CFrame.new(-1.55, 0.3, 0), dark, rock)
		piece("ArmR", Vector3.new(0.8, 2.6, 0.8), CFrame.new(1.55, 0.3, -0.3), dark, rock)
		piece("Menhir", Vector3.new(1.0, 1.0, 4.4), CFrame.new(1.6, -0.9, -2.4) * CFrame.Angles(0.25, 0, 0), Color3.fromRGB(96, 92, 88), rock)
		for _, side in { -1, 1 } do
			piece("Leg", Vector3.new(0.9, 1.6, 0.9), CFrame.new(0.6 * side, -1.7, 0), dark, rock)
		end
	elseif def.look == "sandman" then
		-- 샌드맨(설계): 모래가 뭉쳐 선 사람 꼴, 아래로 갈수록 모래 더미로 풀린다
		local sand = { Material = Enum.Material.Sand }
		piece("Body", Vector3.new(1.8, 2.4, 1.3), CFrame.new(0, 0.5, 0), c, sand)
		piece("Skirt", Vector3.new(2.8, 1.4, 2.6), CFrame.new(0, -1.2, 0), c:Lerp(Color3.new(0, 0, 0), 0.12), { Shape = Enum.PartType.Ball, Material = Enum.Material.Sand })
		piece("Head", Vector3.new(1.3, 1.4, 1.3), CFrame.new(0, 2.3, 0), c, { Shape = Enum.PartType.Ball, Material = Enum.Material.Sand })
		piece("EyeL", Vector3.new(0.28, 0.2, 0.1), CFrame.new(-0.28, 2.4, -0.6), Color3.fromRGB(26, 20, 14))
		piece("EyeR", Vector3.new(0.28, 0.2, 0.1), CFrame.new(0.28, 2.4, -0.6), Color3.fromRGB(26, 20, 14))
		for _, side in { -1, 1 } do
			piece("Arm", Vector3.new(0.6, 2.2, 0.6), CFrame.new(1.2 * side, 0.4, -0.2) * CFrame.Angles(0.2, 0, 0.15 * side), c, sand)
		end
	elseif def.look == "worm" then
		-- 샌드웜(설계): 모래에서 솟은 앞몸, 고리 마디와 이빨 두른 둥근 입
		local segs = { { 0, 0, 2.0 }, { 0.7, -0.5, 1.85 }, { 1.5, -1.1, 1.7 }, { 2.3, -1.5, 1.55 }, { 3.0, -1.8, 1.45 } }
		for k, sg in segs do
			piece(if k == 1 then "Body" else "Seg", Vector3.new(sg[3], sg[3], sg[3]), CFrame.new(0, sg[1], sg[2]), if k % 2 == 0 then dark else c, ball)
		end
		piece("Mouth", Vector3.new(0.2, 1.2, 1.2), CFrame.new(0, 3.1, -2.55) * CFrame.Angles(0, math.pi / 2, -0.5), Color3.fromRGB(40, 16, 14),
			{ Shape = Enum.PartType.Cylinder })
		for n = 0, 5 do
			local a = n / 6 * math.pi * 2
			piece("Tooth", Vector3.new(0.14, 0.14, 0.4), CFrame.new(math.cos(a) * 0.55, 3.1 + math.sin(a) * 0.5, -2.62), Color3.fromRGB(230, 222, 200))
		end
	elseif def.look == "deathworm" then
		-- 데쓰웜(설계): 원작대로 상체만 땅 위로 솟은 거대한 벌레, 꼭대기에 이빨 두른 입이 앞을 본다
		local segs = { { 0, 0, 3.2 }, { 2.4, -0.2, 3.0 }, { 4.6, -0.5, 2.8 }, { 6.6, -0.9, 2.6 }, { 8.4, -1.4, 2.4 } }
		for k, sg in segs do
			piece(if k == 1 then "Body" else "Seg", Vector3.new(sg[3], sg[3], sg[3]), CFrame.new(0, sg[1], sg[2]), if k % 2 == 0 then dark else c, ball)
			piece("Plate", Vector3.new(sg[3] * 0.9, 0.5, sg[3] * 0.6), CFrame.new(0, sg[1] + sg[3] * 0.3, sg[2] + sg[3] * 0.3) * CFrame.Angles(-0.5, 0, 0),
				Color3.fromRGB(70, 54, 40), { Material = Enum.Material.Slate })
		end
		piece("Mouth", Vector3.new(0.3, 2.0, 2.0), CFrame.new(0, 9.0, -2.6) * CFrame.Angles(0, math.pi / 2, -0.35), Color3.fromRGB(46, 12, 10),
			{ Shape = Enum.PartType.Cylinder })
		for n = 0, 7 do
			local a = n / 8 * math.pi * 2
			piece("Tooth", Vector3.new(0.22, 0.22, 0.7), CFrame.new(math.cos(a) * 0.9, 9.0 + math.sin(a) * 0.85, -2.85), Color3.fromRGB(236, 228, 206))
		end
	elseif def.kind == "dummy" then
		-- 훈련장 허수아비: 나무 기둥 + 짚 몸통 + 가로 막대 팔
		local wood = Color3.fromRGB(110, 78, 48)
		piece("Post", Vector3.new(0.5, 5, 0.5), CFrame.new(0, -0.5, 0), wood, { Material = Enum.Material.Wood })
		piece("Body", Vector3.new(1.8, 2.2, 1.2), CFrame.new(0, 0.6, 0), c, { Material = Enum.Material.Fabric })
		piece("Arms", Vector3.new(3.6, 0.35, 0.35), CFrame.new(0, 1.2, 0), wood, { Material = Enum.Material.Wood })
		piece("Head", Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, 2.3, 0), c, { Shape = Enum.PartType.Ball, Material = Enum.Material.Fabric })
		piece("Target", Vector3.new(0.9, 0.9, 0.1), CFrame.new(0, 0.7, -0.62), Color3.fromRGB(200, 60, 50), { Material = Enum.Material.SmoothPlastic })
	else -- wolf
		-- 칼날늑대: 등에 칼날이 돋은 늑대
		piece("Body", Vector3.new(1.8, 1.6, 4.4), CFrame.new(0, 0.3, 0), c)
		piece("Head", Vector3.new(1.4, 1.3, 1.6), CFrame.new(0, 0.9, -2.7), c)
		piece("Snout", Vector3.new(0.8, 0.7, 1.1), CFrame.new(0, 0.65, -3.8), dark)
		piece("EarL", Vector3.new(0.3, 0.7, 0.3), CFrame.new(-0.45, 1.75, -2.4), dark)
		piece("EarR", Vector3.new(0.3, 0.7, 0.3), CFrame.new(0.45, 1.75, -2.4), dark)
		piece("EyeL", Vector3.new(0.25, 0.25, 0.2), CFrame.new(-0.38, 1.05, -3.45), Color3.fromRGB(255, 200, 60), neonEye)
		piece("EyeR", Vector3.new(0.25, 0.25, 0.2), CFrame.new(0.38, 1.05, -3.45), Color3.fromRGB(255, 200, 60), neonEye)
		for _, side in { -1, 1 } do
			piece("LegF", Vector3.new(0.5, 2.2, 0.5), CFrame.new(0.65 * side, -1.4, -1.5), dark)
			piece("LegB", Vector3.new(0.5, 2.2, 0.5), CFrame.new(0.65 * side, -1.4, 1.5), dark)
		end
		piece("Tail", Vector3.new(0.4, 0.4, 2), CFrame.new(0, 0.7, 2.9) * CFrame.Angles(0.5, 0, 0), dark)
		for n = 0, 3 do
			piece("Blade", Vector3.new(0.12, 1.3, 1.0), CFrame.new(0, 1.55, -1.3 + n * 0.95) * CFrame.Angles(-0.4, 0, 0),
				Color3.fromRGB(205, 215, 230), { Material = Enum.Material.Metal })
		end
	end

	-- 발이 땅에 닿게 HipHeight 계산
	local lowest = 0
	for _, p in visual do
		local rel = root.CFrame:PointToObjectSpace(p.Position)
		local bottom = rel.Y - p.Size.Y / 2
		if p.Shape == Enum.PartType.Ball then
			bottom = rel.Y - p.Size.X / 2
		end
		lowest = math.min(lowest, bottom)
	end
	local hipHeight = math.max(0.1, -lowest - root.Size.Y / 2)

	local hum = Instance.new("Humanoid")
	hum.MaxHealth = def.hp
	hum.Health = def.hp
	hum.WalkSpeed = def.speed
	hum.HipHeight = hipHeight
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum.Parent = model

	-- 머리 위 이름 + 체력바 (정예: 이름 앞 금빛 ◆, 바에 금테, 몸에 금빛 윤곽)
	local elite = def.rank == "elite"
	local gui = Instance.new("BillboardGui")
	gui.Name = "Bar"
	gui.Size = UDim2.fromOffset(if elite then 110 else 90, 26)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.6 * s, 0)
	gui.MaxDistance = 60
	gui.Adornee = root
	gui.Parent = model
	local nameLabel = Instance.new("TextLabel")
	nameLabel.BackgroundTransparency = 1
	nameLabel.Size = UDim2.new(1, 0, 0, 14)
	nameLabel.FontFace = UITheme.Bold
	nameLabel.TextSize = 12
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextStrokeTransparency = 0.5
	nameLabel.RichText = true
	nameLabel.Text = if elite then '<font color="#D6B46C">◆</font> ' .. def.name else def.name
	nameLabel.Parent = gui
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Position = UDim2.fromOffset(5, 16)
	back.Size = UDim2.new(1, -10, 0, 6)
	back.BackgroundColor3 = Color3.fromRGB(30, 25, 30)
	back.BorderSizePixel = 0
	back.Parent = gui
	if elite then
		local rim = Instance.new("UIStroke")
		rim.Color = Color3.fromRGB(138, 116, 72)
		rim.Thickness = 1
		rim.Parent = back
		local hl = Instance.new("Highlight")
		hl.FillTransparency = 1
		hl.OutlineColor = Color3.fromRGB(214, 180, 108)
		hl.OutlineTransparency = 0.35
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = model
	end
	-- 하얀 지연 띠: 클라이언트(MonsterBars)가 깎인 만큼 잠깐 남겼다가 줄인다
	local lag = Instance.new("Frame")
	lag.Name = "Lag"
	lag.Size = UDim2.fromScale(1, 1)
	lag.BackgroundColor3 = Color3.fromRGB(239, 233, 220)
	lag.BorderSizePixel = 0
	lag.ZIndex = 1
	lag.Parent = back
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(220, 70, 70)
	fill.BorderSizePixel = 0
	fill.ZIndex = 2
	fill.Parent = back

	return model, hum, root, fill, gui, visual, hipHeight
end

local function groundY(pos: Vector3): number
	local hit = Workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -40, 0), LOS_PARAMS)
	return hit and hit.Position.Y or pos.Y
end

---------------------------------------------------------------- 숨기·드러내기 (노움)
local function setHidden(rec, hidden: boolean)
	rec.hidden = hidden
	rec.model:SetAttribute("Hidden", hidden)
	rec.bar.Enabled = not hidden
	for _, p in rec.visual do
		if hidden then
			p.Transparency = 0.9
		else
			TweenService:Create(p, TweenInfo.new(0.35), { Transparency = 0 }):Play()
		end
	end
end

-- 샌드웜: 모래 속에 있을 때는 몸이 안 보이고 모래 둔덕만 움직인다(맞지도 않는다)
local function setSubmerged(rec, on: boolean)
	rec.submerged = on
	rec.bar.Enabled = not on
	rec.root.CanCollide = not on
	for _, p in rec.visual do
		p.Transparency = if on then 1 else 0
	end
	if rec.mound then
		rec.mound.Transparency = if on then 0 else 1
	end
end

---------------------------------------------------------------- 생성·무리
local function spawnOne(id: string, pos: Vector3, group, elite: boolean?)
	local def = if elite then Monsters.elite(id) else Monsters.list[id]
	local gy = groundY(pos)
	local model, hum, root, fill, bar, visual, hip = buildModel(def, CFrame.new(pos.X, gy + 10, pos.Z))
	local y = gy + root.Size.Y / 2 + hip + 0.05
	model:PivotTo(CFrame.new(pos.X, y, pos.Z) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
	model:SetAttribute("MonsterId", id)
	model:SetAttribute("DisplayName", def.name)
	model:SetAttribute("MaxHp", def.hp)
	model:SetAttribute("Hp", def.hp)
	if elite then
		model:SetAttribute("Elite", true) -- 클라이언트가 화면 위 큰 체력바를 띄운다
	end
	model.Parent = folder
	root:SetNetworkOwner(nil)

	local rec = {
		id = id, def = def, model = model, hum = hum, root = root, fill = fill, bar = bar, visual = visual,
		hp = def.hp, dead = false, home = Vector3.new(pos.X, y, pos.Z),
		target = nil :: Player?, attacking = false, nextAttack = 0, nextThrow = 0, nextWander = 0,
		damagers = {} :: { [Player]: number }, status = {}, nextDot = 0, group = group,
		hidden = false, sleeping = false, lastSeen = 0,
		nav = if group and group.nav then group.nav elseif group and group.noNav then false else nil, -- false = 곧장(트인 숲), 객체 = 그 지역 길찾기(협곡 미로)
		bold = group and group.bold or false, -- 큰 무리(2층): 거리 두지 않고 몰려든다
		flank = if math.random() < 0.5 then -1 else 1, -- 둘씩 양옆에서 끼고 들어올 때 쓰는 쪽
		lastShot = 0,
	}
	MonsterService.active[model] = rec
	rec.born = os.clock()
	if def.kind == "gnome" or def.kind == "mole" or def.hideIdle then
		setHidden(rec, true)
	end
	if def.kind == "worm" then
		-- 모래 속을 기어 다닐 때 보이는 둔덕
		local mound = Instance.new("Part")
		mound.Name = "Mound"
		mound.Shape = Enum.PartType.Ball
		mound.Size = Vector3.new(3.2, 1.6, 3.2) * def.scale
		mound.Material = Enum.Material.Sand
		mound.Color = Color3.fromRGB(128, 104, 74)
		mound.CanCollide = false
		mound.CanQuery = false
		mound.CanTouch = false
		mound.Massless = true
		mound.CFrame = root.CFrame * CFrame.new(0, -(root.Size.Y / 2 + hip), 0)
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = mound
		w.Parent = mound
		mound.Parent = model
		rec.mound = mound
		setSubmerged(rec, true)
	end
	if group then
		table.insert(group.members, rec)
		group.alive += 1
	end
	return rec
end

-- 무리 하나를 만든다. positions = 위치 목록. onWiped = 전멸했을 때 불릴 함수
function MonsterService.spawnGroup(id: string, positions: { Vector3 }, onWiped: (() -> ())?)
	local group = { id = id, members = {}, alive = 0, onWiped = onWiped }
	local base = Monsters.list[id]
	local chance = Workspace:GetAttribute("EliteChance") or Monsters.ELITE.groupChance -- 테스트용 덮어쓰기
	local eliteAt = if base and base.rank == "normal" and math.random() < chance then math.random(#positions) else 0
	for i, pos in positions do
		spawnOne(id, pos, group, i == eliteAt)
	end
	return group
end

-- 여러 종류가 섞인 무리. entries = { {id, pos} }, opts.noNav = 길찾기 없이 곧장 움직임(트인 지형)
function MonsterService.spawnMixed(entries, onWiped: (() -> ())?, opts)
	opts = opts or {}
	local group = { id = entries[1] and entries[1].id, members = {}, alive = 0, onWiped = onWiped, noNav = opts.noNav, nav = opts.nav, bold = opts.bold }
	local chance = Workspace:GetAttribute("EliteChance") or Monsters.ELITE.groupChance
	local eliteAt = if #entries > 0 and math.random() < chance then math.random(#entries) else 0
	for i, e in entries do
		local base = Monsters.list[e.id]
		if base then
			spawnOne(e.id, e.pos, group, i == eliteAt and base.rank == "normal")
		end
	end
	return group
end

function MonsterService.spawn(id: string, pos: Vector3, elite: boolean?)
	return spawnOne(id, pos, nil, elite)
end

local function alertGroup(rec, player: Player)
	local group = rec.group
	if not group then
		rec.target = player
		return
	end
	for _, m in group.members do
		if not m.dead and m.target == nil then
			m.target = player
			if m.hidden then
				setHidden(m, false)
			end
		end
	end
	rec.target = player
end

---------------------------------------------------------------- 사망: 빛나는 먼지로 부서진다 (원작)
local function crumble(rec)
	rec.root.Anchored = true
	local att = Instance.new("Attachment")
	att.Position = Vector3.new(0, 0.5, 0)
	att.Parent = rec.root
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 0
	pe.LightEmission = 1
	pe.Color = ColorSequence.new(Color3.fromRGB(225, 210, 255), Color3.fromRGB(255, 255, 255))
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(0.6, 1.3)
	pe.Speed = NumberRange.new(2, 8)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Acceleration = Vector3.new(0, 3, 0)
	pe.Drag = 2.5
	pe.Parent = att
	pe:Emit(math.floor(30 * rec.def.scale + 15))
	for _, p in rec.visual do
		TweenService:Create(p, TweenInfo.new(0.25), { Transparency = 1, Size = p.Size * 0.6 }):Play()
	end
	rec.bar:Destroy()
	task.delay(1.6, function()
		rec.model:Destroy()
	end)
end

local function killMonster(rec)
	rec.dead = true
	MonsterService.active[rec.model] = nil
	rec.hum.WalkSpeed = 0

	local def = rec.def
	local exp = Progression.monsterExp(def)
	local top, topDmg = nil, 0
	for player, dmg in rec.damagers do
		if player.Parent and dmg > 0 then
			-- 처치 보상은 경험치만(12-02 확정). 돈은 마석·전리품을 들고 나와 상점에 팔아서 번다
			PlayerData.addExp(player, exp)
			Remotes.CombatEvent:FireClient(player, { t = "reward", exp = exp })
			QuestService.progress(player, "kill")
			if dmg > topDmg then
				top, topDmg = player, dmg
			end
		end
	end
	for _, fn in MonsterService.killListeners do
		task.spawn(fn, rec, rec.damagers, top)
	end
	crumble(rec)

	local group = rec.group
	if group then
		group.alive -= 1
		if group.alive <= 0 and group.onWiped then
			task.spawn(group.onWiped)
		end
	end
end

function MonsterService.damage(rec, amount: number, attacker: Player?, crit: boolean?): number?
	if rec.dead or rec.submerged then -- 모래 속 샌드웜은 맞지 않는다
		return nil
	end
	amount = math.max(1, math.floor(amount + 0.5))
	if rec.def.dummy then -- 허수아비: 숫자만 뜨고 쓰러지지 않음
		if MonsterService.onDamaged then
			MonsterService.onDamaged(attacker, rec, amount, crit == true)
		end
		if attacker and MonsterService.onDummyHit then
			MonsterService.onDummyHit(attacker, rec, amount)
		end
		return amount
	end
	rec.hp -= amount
	rec.hum.Health = math.max(rec.hp, 0)
	rec.fill.Size = UDim2.fromScale(math.clamp(rec.hp / rec.def.hp, 0, 1), 1)
	rec.model:SetAttribute("Hp", math.max(rec.hp, 0))
	if rec.hidden then
		setHidden(rec, false)
	end
	rec.lastHurt = os.clock()
	local stun = rec.status.stun
	if stun and stun.breakOnHit then -- 정수 「진압」: 피해를 입으면 풀린다(원작)
		rec.status.stun = nil
	end
	if attacker then
		rec.damagers[attacker] = (rec.damagers[attacker] or 0) + amount
		if rec.def.kind == "banshee" and not rec.grudge then
			rec.grudge = attacker -- 「원한의 징표」
			if MonsterService.onGrudge then
				MonsterService.onGrudge(attacker, rec)
			end
		end
		if not rec.target and rec.def.kind ~= "critter" then
			alertGroup(rec, attacker)
		end
	end
	if MonsterService.onDamaged then
		MonsterService.onDamaged(attacker, rec, amount, crit == true)
	end
	if rec.hp <= 0 then
		killMonster(rec)
	end
	return amount
end

function MonsterService.knockback(rec, dir: Vector3, dist: number, duration: number)
	if rec.dead then
		return
	end
	local flatDir = Vector3.new(dir.X, 0, dir.Z)
	if flatDir.Magnitude < 0.01 then
		return
	end
	pushRoot(rec.root, flatDir.Unit * (dist / duration), duration)
end

---------------------------------------------------------------- 목표 고르기
local function inSafe(pos: Vector3): boolean
	local nav = MonsterService.nav
	return nav ~= nil and nav:isSafe(pos)
end

local function validTarget(player: Player?)
	if not player or not player.Parent then
		return nil, nil
	end
	local hum, root = playerParts(player)
	if not root then
		return nil, nil
	end
	if MonsterService.isHidden and MonsterService.isHidden(player) then
		return nil, nil
	end
	if inSafe(root.Position) then -- 기념비 공동(안전지대)에 있는 사람은 건드리지 않는다
		return nil, nil
	end
	return hum, root
end

local function eye(rec): Vector3
	return rec.root.Position + Vector3.new(0, 1.2 * rec.def.scale, 0)
end

local function canNotice(rec, root: BasePart): boolean
	local def = rec.def
	local d = flatDist(rec.root.Position, root.Position)
	if math.abs(rec.root.Position.Y - root.Position.Y) > 14 then
		return false
	end
	local kind = def.kind
	if kind == "banshee" or kind == "critter" then -- 밴시는 먼저 치지 않는다(원작), 해골쥐는 싸우지 않는다
		return false
	elseif kind == "gnome" or kind == "mole" then
		return d <= def.reveal
	elseif kind == "worm" or kind == "deathworm" then -- 땅울림으로 안다(보지 않아도)
		return d <= def.aggro
	elseif kind == "wolf" then
		return d <= def.smell or (d <= def.aggro and hasLOS(eye(rec), root.Position))
	end
	return d <= def.aggro and hasLOS(eye(rec), root.Position)
end

local function pickTarget(rec, now: number): Player?
	local taunt = rec.status.taunt
	if taunt and taunt.untilT > now and validTarget(taunt.player) then
		return taunt.player
	end
	if rec.grudge then -- 밴시 「원한의 징표」: 먼저 친 사람을 끝까지 쫓는다(원작: 미궁을 나갈 때까지)
		if validTarget(rec.grudge) then
			return rec.grudge
		end
	end
	if rec.target then
		local _, r = validTarget(rec.target)
		-- 지역 길찾기(협곡 미로)가 있는 무리·영역형(데스핀드)은 집에서 잰다
		local from = if type(rec.nav) == "table" or rec.def.homeLeash then rec.home else rec.root.Position
		if r and flatDist(from, r.Position) <= rec.def.leash then
			return rec.target
		end
		rec.target = nil
	end
	for _, p in Players:GetPlayers() do
		local _, r = validTarget(p)
		if r and canNotice(rec, r) then
			alertGroup(rec, p)
			return p
		end
	end
	return nil
end

---------------------------------------------------------------- 이동
local function moveToward(rec, goal: Vector3)
	local nav = if rec.nav == false then nil elseif rec.nav then rec.nav else MonsterService.nav
	local pos = rec.root.Position
	if nav and not (flatDist(pos, goal) < 30 and hasLOS(eye(rec), goal + Vector3.new(0, 1, 0))) then
		local wp = nav:nextPoint(pos, goal)
		if wp then
			rec.hum:MoveTo(wp)
		else
			rec.hum:MoveTo(pos)
		end
	else
		rec.hum:MoveTo(goal)
	end
end

local function faceTowards(rec, pos: Vector3)
	local rp = rec.root.Position
	local flat = Vector3.new(pos.X, rp.Y, pos.Z)
	if (flat - rp).Magnitude > 0.1 then
		rec.root.CFrame = CFrame.lookAt(rp, flat)
	end
end

local function flash(rec, color: Color3)
	local p = rec.model:FindFirstChild("Body") :: BasePart?
	if p then
		local base = rec.def.color
		p.Color = color
		TweenService:Create(p, TweenInfo.new(0.35), { Color = base }):Play()
	end
end

---------------------------------------------------------------- 공격
local function throwStone(rec, target: Player)
	local def = rec.def
	local _, tr = playerParts(target)
	if not tr then
		return
	end
	local origin = eye(rec)
	local aim = tr.Position + Vector3.new(0, 0.5, 0)
	local dir = aim - origin
	if dir.Magnitude < 0.1 then
		return
	end
	dir = dir.Unit
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(0.8, 0.8, 0.8)
	part.Material = Enum.Material.Slate
	part.Color = Color3.fromRGB(110, 104, 98)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CFrame = CFrame.new(origin)
	part.Parent = folder
	task.spawn(function()
		local pos, traveled, last = origin, 0, os.clock()
		while traveled < def.throwRange + 10 and part.Parent do
			local now = os.clock()
			local dt = math.min(now - last, 0.1)
			last = now
			local step = dir * def.projSpeed * dt
			if Workspace:Raycast(pos, step, LOS_PARAMS) then
				break
			end
			pos += step
			traveled += step.Magnitude
			part.CFrame = CFrame.new(pos)
			for _, p in Players:GetPlayers() do
				local _, r = playerParts(p)
				if r and (r.Position - pos).Magnitude <= 2.6 then
					if MonsterService.damagePlayer then
						MonsterService.damagePlayer(p, def.atk * def.throwMult, pos, { source = rec, ranged = true })
					end
					part:Destroy()
					return
				end
			end
			task.wait()
		end
		part:Destroy()
	end)
end

-- 몬스터 공격이 플레이어에게 줄 경직·넉백. 정예는 묵직하게(밀리고 움찔), knock·stagger 는 기본값
local function hitOpts(rec, knock: number, stagger: number)
	local o = { source = rec }
	if rec.def.rank == "elite" then
		knock, stagger = math.max(knock, 5), math.max(stagger, 0.35)
	end
	if knock > 0 then
		o.knock = knock
	end
	if stagger > 0 then
		o.stagger = stagger
	end
	return o
end

local function startMelee(rec, target: Player, now: number, onHit: ((Player) -> ())?)
	local def = rec.def
	local _, tr = playerParts(target)
	if not tr then
		return
	end
	rec.attacking = true
	rec.nextAttack = now + def.windup + def.cooldown
	rec.hum:MoveTo(rec.root.Position)
	faceTowards(rec, tr.Position)
	flash(rec, Color3.fromRGB(255, 70, 60)) -- 공격 예고
	task.delay(def.windup, function()
		if rec.dead then
			return
		end
		if rec.status.stun or rec.status.fear then -- 준비 중에 기절·공포에 걸리면 공격 취소
			rec.attacking = false
			return
		end
		local _, r = playerParts(target)
		if r and flatDist(rec.root.Position, r.Position) <= def.attackRange + rec.def.radius + 1 and not inSafe(r.Position) then
			if MonsterService.damagePlayer then
				MonsterService.damagePlayer(target, def.atk, rec.root.Position, hitOpts(rec, 0, 0))
			end
			if onHit then
				onHit(target)
			end
		end
		rec.attacking = false
	end)
end

-- 고블린 궁수 화살: 독 화살촉(마비 독)
local function shootArrow(rec, target: Player)
	local def = rec.def
	local _, tr = playerParts(target)
	if not tr then
		return
	end
	local origin = eye(rec)
	local dir = (tr.Position + Vector3.new(0, 0.5, 0)) - origin
	if dir.Magnitude < 0.1 then
		return
	end
	dir = dir.Unit
	local part = Instance.new("Part")
	if def.bolt then -- 스켈레톤 메이지 마력탄
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.new(1.2, 1.2, 1.2)
		part.Material = Enum.Material.Neon
		part.Color = def.bolt
	else
		part.Size = Vector3.new(0.12, 0.12, 2.2)
		part.Material = Enum.Material.Wood
		part.Color = Color3.fromRGB(120, 96, 64)
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CFrame = CFrame.lookAt(origin, origin + dir)
	part.Parent = folder
	task.spawn(function()
		local pos, traveled, last = origin, 0, os.clock()
		while traveled < def.shootRange + 12 and part.Parent do
			local now = os.clock()
			local dt = math.min(now - last, 0.1)
			last = now
			local stepV = dir * def.projSpeed * dt
			if Workspace:Raycast(pos, stepV, LOS_PARAMS) then
				break
			end
			pos += stepV
			traveled += stepV.Magnitude
			part.CFrame = CFrame.lookAt(pos, pos + dir)
			for _, p in Players:GetPlayers() do
				local _, r = playerParts(p)
				if r and (r.Position - pos).Magnitude <= 2.4 then
					if MonsterService.damagePlayer then
						MonsterService.damagePlayer(p, def.atk, pos, { source = rec, ranged = true })
					end
					if MonsterService.statusPlayer and (def.poison or def.slow) then
						MonsterService.statusPlayer(p, { poison = def.poison, slow = def.slow })
					end
					part:Destroy()
					return
				end
			end
			task.wait()
		end
		part:Destroy()
	end)
end

-- 밴시 비명(설계): 잠깐 모았다가 둘레의 플레이어에게 피해 + 둔화
local function startWail(rec, now: number)
	local def = rec.def
	rec.attacking = true
	rec.nextAttack = now + def.windup + def.cooldown
	rec.hum:MoveTo(rec.root.Position)
	flash(rec, Color3.fromRGB(200, 220, 255))
	task.delay(def.windup, function()
		if rec.dead then
			return
		end
		if rec.status.stun or rec.status.fear then
			rec.attacking = false
			return
		end
		local c = rec.root.Position
		Remotes.CombatEvent:FireAllClients({ t = "burst", pos = c, r = def.attackRange, color = Color3.fromRGB(190, 210, 235), dur = 0.6 })
		for _, p in Players:GetPlayers() do
			local _, r = playerParts(p)
			if r and flatDist(c, r.Position) <= def.attackRange and not inSafe(r.Position) then
				if MonsterService.damagePlayer then
					MonsterService.damagePlayer(p, def.atk, c, { source = rec, magic = true })
				end
				if MonsterService.statusPlayer then
					MonsterService.statusPlayer(p, { slow = { mult = 0.6, dur = 2 } })
				end
			end
		end
		rec.attacking = false
	end)
end

-- 홉고블린 내려찍기: 오래 들어 올렸다가 앞쪽 땅을 찍어 둘레를 밀쳐낸다(설계)
local function startSlam(rec, now: number)
	local def = rec.def
	local slam = def.slam
	rec.attacking = true
	rec.nextSlam = now + slam.cd
	rec.nextAttack = now + slam.windup + def.cooldown
	rec.hum:MoveTo(rec.root.Position)
	flash(rec, Color3.fromRGB(255, 140, 40))
	task.delay(slam.windup, function()
		if rec.dead then
			return
		end
		if rec.status.stun or rec.status.fear then
			rec.attacking = false
			return
		end
		local s = def.scale
		local center = rec.root.Position + rec.root.CFrame.LookVector * slam.reach * s
		Remotes.CombatEvent:FireAllClients({ t = "burst", pos = center - Vector3.new(0, 2, 0), r = slam.radius, color = Color3.fromRGB(150, 110, 70), dur = 0.45 })
		for _, p in Players:GetPlayers() do
			local _, r = playerParts(p)
			if r and flatDist(center, r.Position) <= slam.radius and math.abs(r.Position.Y - center.Y) < 8 and not inSafe(r.Position) then
				if MonsterService.damagePlayer then
					MonsterService.damagePlayer(p, def.atk * slam.mult, center, hitOpts(rec, slam.knock, slam.stagger))
				end
				if slam.stun and MonsterService.statusPlayer then -- 스톤골렘 「진압」: 잠깐 꼼짝 못 함
					MonsterService.statusPlayer(p, { stun = slam.stun })
				end
			end
		end
		rec.attacking = false
	end)
end

-- 샌드웜 솟구치기(설계): 발밑 모래가 둥글게 일렁인 뒤(예고) 솟구쳐 둘레를 물어뜯고, 잠깐 드러나 있다
local SAND_FX = Color3.fromRGB(176, 146, 104)
local function startEmerge(rec, now: number)
	local def = rec.def
	local em = def.emerge
	rec.attacking = true
	rec.nextAttack = now + em.windup + 0.6
	rec.hum:MoveTo(rec.root.Position)
	local c = rec.root.Position
	local ground = Vector3.new(c.X, groundY(c), c.Z)
	Remotes.CombatEvent:FireAllClients({ t = "zone", pos = ground + Vector3.new(0, 2.4, 0), r = em.radius, color = SAND_FX, hold = em.windup, dur = 0.2 })
	task.delay(em.windup, function()
		if rec.dead then
			return
		end
		setSubmerged(rec, false)
		rec.surfacedUntil = os.clock() + em.surface
		Remotes.CombatEvent:FireAllClients({ t = "burst", pos = ground, r = em.radius * 0.8, color = SAND_FX, dur = 0.5 })
		for _, p in Players:GetPlayers() do
			local _, r = playerParts(p)
			if r and flatDist(ground, r.Position) <= em.radius and math.abs(r.Position.Y - ground.Y) < 10 and not inSafe(r.Position) then
				if MonsterService.damagePlayer then
					MonsterService.damagePlayer(p, def.atk * em.mult, ground, hitOpts(rec, em.knock, em.stagger))
				end
			end
		end
		rec.attacking = false
	end)
end

-- 스톤골렘 「진압」(원작): 대상을 못 움직이게 한다. 피해를 입으면 풀린다(풀리는 처리는 CombatService)
local function startSuppress(rec, target: Player, now: number)
	local def = rec.def
	local sp = def.suppress
	rec.attacking = true
	rec.nextSuppress = now + sp.cd
	rec.nextAttack = now + sp.windup + 0.4
	rec.hum:MoveTo(rec.root.Position)
	local _, tr = playerParts(target)
	if tr then
		faceTowards(rec, tr.Position)
	end
	flash(rec, Color3.fromRGB(255, 160, 70))
	task.delay(sp.windup, function()
		if rec.dead then
			return
		end
		rec.attacking = false
		if rec.status.stun or rec.status.fear then
			return
		end
		local _, r = playerParts(target)
		if r and flatDist(rec.root.Position, r.Position) <= sp.range and not inSafe(r.Position) and MonsterService.statusPlayer then
			Remotes.CombatEvent:FireAllClients({ t = "burst", pos = r.Position, r = 2.6, color = Color3.fromRGB(150, 120, 90), dur = 0.5 })
			MonsterService.statusPlayer(target, { suppress = sp.dur })
		end
	end)
end

-- 데쓰웜이 다시 모래 속으로(보상 없이 사라짐)
local function burrow(rec)
	rec.dead = true
	MonsterService.active[rec.model] = nil
	Remotes.CombatEvent:FireAllClients({ t = "burst", pos = rec.root.Position, r = 10, color = SAND_FX, dur = 0.9 })
	rec.model:Destroy()
end

local function startLunge(rec, target: Player, now: number)
	local def = rec.def
	local _, tr = playerParts(target)
	if not tr then
		return
	end
	rec.attacking = true
	rec.nextAttack = now + def.windup + def.cooldown
	rec.hum:MoveTo(rec.root.Position)
	faceTowards(rec, tr.Position)
	flash(rec, Color3.fromRGB(255, 70, 60))
	task.delay(def.windup, function()
		if rec.dead then
			return
		end
		if rec.status.stun or rec.status.fear then
			rec.attacking = false
			return
		end
		local _, r = playerParts(target)
		if r then
			faceTowards(rec, r.Position)
			local dir = Vector3.new(r.Position.X - rec.root.Position.X, 0, r.Position.Z - rec.root.Position.Z)
			if dir.Magnitude > 0.1 then
				pushRoot(rec.root, dir.Unit * def.lungeSpeed, def.lungeTime)
			end
		end
		task.delay(def.lungeTime, function()
			if not rec.dead then
				local _, r2 = playerParts(target)
				if r2 and not rec.status.stun and flatDist(rec.root.Position, r2.Position) <= def.radius + 4.5 and not inSafe(r2.Position) and MonsterService.damagePlayer then
					MonsterService.damagePlayer(target, def.atk, rec.root.Position, hitOpts(rec, 2, 0.15)) -- 돌진 물기: 살짝 밀리고 움찔
					if def.bleed and MonsterService.statusPlayer then
						MonsterService.statusPlayer(target, { bleed = def.bleed })
					end
					if def.lungeStun and MonsterService.statusPlayer then -- 키메라 울프 무력화
						MonsterService.statusPlayer(target, { stun = def.lungeStun })
					end
				end
				rec.attacking = false
			end
		end)
	end)
end

---------------------------------------------------------------- 상태 이상(몬스터)
-- 기절(빙결 포함)·공포·속박·둔화·화상·독·출혈·도발·표식. 머리 위 바 아래에 표시(속성 Status → 클라이언트 MonsterBars)
local STATUS_ORDER = { "stun", "fear", "root", "slow", "burn", "poison", "bleed", "taunt", "mark" }
local function syncStatus(rec, now: number)
	local parts = {}
	for _, k in STATUS_ORDER do
		local s = rec.status[k]
		if s and (s.untilT or 0) > now then
			local key = if k == "stun" and s.freeze then "freeze" else k
			if (s.stacks or 1) > 1 then
				key ..= ":" .. s.stacks
			end
			table.insert(parts, key)
		end
	end
	local key = table.concat(parts, ",")
	if key ~= rec.statusKey then
		rec.statusKey = key
		rec.model:SetAttribute("Status", key)
	end
end
MonsterService.syncStatus = syncStatus

local function tickStatus(rec, now: number)
	local s = rec.status
	if s.slow and s.slow.untilT <= now then
		s.slow = nil
	end
	if s.taunt and s.taunt.untilT <= now then
		s.taunt = nil
	end
	if s.root and s.root.untilT <= now then
		s.root = nil
	end
	if s.stun and s.stun.untilT <= now then
		s.stun = nil
	end
	if s.fear and s.fear.untilT <= now then
		s.fear = nil
	end
	syncStatus(rec, now)
	if now >= rec.nextDot then
		rec.nextDot = now + 0.5
		for _, k in { "burn", "poison", "bleed" } do
			local st = s[k]
			if st then
				if st.untilT <= now then
					s[k] = nil
				else
					MonsterService.damage(rec, st.dps * (st.stacks or 1) * 0.5, st.owner, false)
					if rec.dead then
						return
					end
				end
			end
		end
	end
end

---------------------------------------------------------------- 한 마리 한 틱
local function anyPlayerNear(pos: Vector3, range: number): boolean
	for _, p in Players:GetPlayers() do
		local _, r = playerParts(p)
		if r and (r.Position - pos).Magnitude <= range then
			return true
		end
	end
	return false
end

local function idle(rec, now: number, speed: number)
	local def = rec.def
	local hum = rec.hum
	local pos = rec.root.Position
	if def.kind == "worm" and not rec.submerged then
		setSubmerged(rec, true)
		rec.surfacedUntil = nil
	end
	if (def.kind == "goblin_archer" or def.hideIdle) and def.stealthAfter then
		-- 궁수는 무리 곁에서 멈춰 은신(원작: 은신 마법, 멈춰 있을수록 투명)
		if flatDist(pos, rec.home) > 6 then
			hum.WalkSpeed = speed * 0.5
			moveToward(rec, rec.home)
		else
			hum:MoveTo(pos)
			if not rec.hidden then
				setHidden(rec, true)
			end
		end
		return
	end
	if def.kind == "ghoul" or def.kind == "gnome" or def.kind == "mole" then
		-- 구울은 개처럼 바닥에 앉아 기다리고, 노움은 숨어서 움직이지 않는다
		if flatDist(pos, rec.home) > 5 then
			hum.WalkSpeed = speed * 0.6
			moveToward(rec, rec.home)
		else
			hum:MoveTo(pos)
			if (def.kind == "gnome" or def.kind == "mole") and not rec.hidden and now - rec.lastSeen > 6 then
				setHidden(rec, true)
			end
		end
		return
	end
	hum.WalkSpeed = speed * 0.5
	if flatDist(pos, rec.home) > 9 then
		if now >= rec.nextWander then
			rec.nextWander = now + 1
			moveToward(rec, rec.home)
		end
	elseif now >= rec.nextWander then
		rec.nextWander = now + 3 + math.random() * 3
		local a = math.random() * math.pi * 2
		hum:MoveTo(rec.home + Vector3.new(math.cos(a), 0, math.sin(a)) * (2 + math.random() * 4))
	end
end

local function step(rec, now: number)
	if rec.dead or rec.def.dummy then
		return
	end
	local def = rec.def
	local hum = rec.hum
	if def.burrowAfter and now - math.max(rec.lastSeen, rec.born or 0) > def.burrowAfter then
		burrow(rec) -- 데쓰웜: 아무도 상대하지 않으면 다시 파고든다
		return
	end

	if not anyPlayerNear(rec.root.Position, MonsterService.activeRange) then
		if not rec.sleeping then
			rec.sleeping = true
			rec.target = nil
			hum:MoveTo(rec.root.Position)
		end
		return
	end
	rec.sleeping = false

	tickStatus(rec, now)
	if rec.dead then
		return
	end
	if def.regen and rec.hp < def.hp and now - (rec.lastHurt or 0) >= def.regenDelay then
		-- 데스핀드 「육체보존」: 한동안 안 맞으면 빠르게 아문다
		rec.hp = math.min(def.hp, rec.hp + def.hp * def.regen * 0.1)
		rec.hum.Health = rec.hp
		rec.fill.Size = UDim2.fromScale(math.clamp(rec.hp / def.hp, 0, 1), 1)
		rec.model:SetAttribute("Hp", rec.hp)
	end
	if rec.status.stun then -- 기절: 움직이지도 공격하지도 못함
		hum.WalkSpeed = 0
		hum:MoveTo(rec.root.Position)
		return
	end
	local fear = rec.status.fear
	if fear then -- 공포: 공격을 멈추고 무서운 쪽 반대로 달아난다
		local pos = rec.root.Position
		local away = Vector3.new(pos.X - fear.from.X, 0, pos.Z - fear.from.Z)
		if away.Magnitude < 0.1 then
			away = -rec.root.CFrame.LookVector
		end
		hum.WalkSpeed = def.speed * 0.9 * (rec.status.slow and rec.status.slow.mult or 1)
		hum:MoveTo(pos + Vector3.new(away.X, 0, away.Z).Unit * 8)
		return
	end

	local speed = def.speed * (rec.status.slow and rec.status.slow.mult or 1)
	if rec.status.root then -- 속박(정수 덫 등): 그 자리에 묶임
		speed = 0
		hum:MoveTo(rec.root.Position)
		if not rec.attacking then
			return
		end
	end
	local target = pickTarget(rec, now)
	if not target then
		if not rec.attacking then
			idle(rec, now, speed)
		end
		return
	end
	rec.lastSeen = now
	if rec.attacking then
		-- 안전장치: 공격 중 표시가 3초 넘게 안 풀리면(중간에 끊긴 공격) 풀어 준다 → 제자리에 굳지 않게
		rec.attackSince = rec.attackSince or now
		if now - rec.attackSince < 3 then
			return
		end
		rec.attacking = false
	end
	rec.attackSince = nil
	local _, tr = playerParts(target)
	if not tr then
		return
	end
	-- 걸림 풀기: 쫓는 중인데 1.2초 동안 거의 못 움직였으면 점프 + 옆으로 비켜 걷기(지형 턱·좁은 길 모서리)
	local here = rec.root.Position
	if not rec.stuckAt or (here - rec.stuckAt).Magnitude > 1.5 then
		rec.stuckAt, rec.stuckSince = here, now
	elseif now - rec.stuckSince > 1.2 and flatDist(here, tr.Position) > def.attackRange + def.radius + 2
		and flatDist(hum.WalkToPoint, here) > 3 then -- 일부러 서 있는 경우(거리 유지·조준)는 빼고, 가려는 곳이 있는데 못 갈 때만
		rec.stuckSince = now
		hum.Jump = true
		local side = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
		if side.Magnitude > 0.05 then
			hum:MoveTo(here + side.Unit * 6)
			return
		end
	end
	hum.WalkSpeed = speed
	local pos = rec.root.Position
	local d = flatDist(pos, tr.Position)
	local kind = def.kind

	if kind == "goblin" and rec.bold then
		-- 2층 큰 무리: 그르륵거리며 몰려들고, 둘씩 양옆에서 끼고 들어온다(원작 12·13화)
		if d <= def.attackRange and now >= rec.nextAttack then
			startMelee(rec, target, now, function(p)
				if MonsterService.statusPlayer then
					MonsterService.statusPlayer(p, { poison = def.poison })
				end
			end)
		elseif d > def.attackRange * 0.85 then
			local toMe = Vector3.new(pos.X - tr.Position.X, 0, pos.Z - tr.Position.Z)
			local goal = tr.Position
			if d > def.attackRange + 3 and toMe.Magnitude > 0.1 then
				local side = Vector3.new(-toMe.Unit.Z, 0, toMe.Unit.X) * rec.flank
				goal = tr.Position + side * 4
			end
			moveToward(rec, goal)
		else
			hum:MoveTo(pos)
		end
	elseif kind == "goblin_sword" then
		-- 고블린 검사: 뒤로 돌아 들어와 시미터로 휘둘러 벤다(원작 13화)
		if d <= def.attackRange and now >= rec.nextAttack then
			startMelee(rec, target, now, nil)
		elseif d > 16 then
			moveToward(rec, tr.Position)
		else
			local back = tr.Position - tr.CFrame.LookVector * 4
			if flatDist(pos, back) > 1.5 then
				moveToward(rec, back)
			else
				hum:MoveTo(pos)
				faceTowards(rec, tr.Position)
			end
		end
	elseif kind == "goblin_archer" or kind == "archer" then
		-- 고블린 궁수: 거리를 벌리고 독 화살, 멈춰 있으면 은신
		local canShoot = d <= def.shootRange and now >= rec.nextThrow and hasLOS(eye(rec), tr.Position)
		if canShoot then
			rec.nextThrow = now + def.shootCd + math.random() * 0.6
			rec.lastShot = now
			if rec.hidden then
				setHidden(rec, false)
			end
			hum:MoveTo(pos)
			faceTowards(rec, tr.Position)
			shootArrow(rec, target)
		elseif d <= def.attackRange and now >= rec.nextAttack then
			startMelee(rec, target, now, nil)
		elseif d < def.keepAway - 3 then -- 움직이면 은신이 풀린다
			local away = Vector3.new(pos.X - tr.Position.X, 0, pos.Z - tr.Position.Z)
			if away.Magnitude > 0.1 then
				hum:MoveTo(pos + away.Unit * 6)
			end
			if rec.hidden then
				setHidden(rec, false)
			end
		elseif d > def.shootRange - 4 then
			moveToward(rec, tr.Position)
			if rec.hidden then
				setHidden(rec, false)
			end
		else
			hum:MoveTo(pos)
			faceTowards(rec, tr.Position)
			if def.stealthAfter and not rec.hidden and now - rec.lastShot >= def.stealthAfter then
				setHidden(rec, true)
			end
		end
	elseif kind == "goblin" then
		-- 거리를 두고 따라오며 돌을 던지고, 붙으면 독 단검
		if d <= def.attackRange and now >= rec.nextAttack then
			startMelee(rec, target, now, function(p)
				if MonsterService.statusPlayer then
					MonsterService.statusPlayer(p, { poison = def.poison })
				end
			end)
		elseif d > 16 then
			moveToward(rec, tr.Position)
		elseif d < def.keepAway - 2 then
			local away = Vector3.new(pos.X - tr.Position.X, 0, pos.Z - tr.Position.Z)
			if away.Magnitude > 0.1 then
				hum:MoveTo(pos + away.Unit * 6)
			end
		else
			hum:MoveTo(pos)
			faceTowards(rec, tr.Position)
		end
		if not rec.attacking and d > def.attackRange + 1 and d <= def.throwRange and now >= rec.nextThrow
			and hasLOS(eye(rec), tr.Position) then
			rec.nextThrow = now + def.throwCd + math.random() * 0.8
			faceTowards(rec, tr.Position)
			throwStone(rec, target)
		end
	elseif kind == "wolf" then
		if d <= def.attackRange and now >= rec.nextAttack and hasLOS(eye(rec), tr.Position) then
			startLunge(rec, target, now)
		elseif d > def.attackRange * 0.8 then
			moveToward(rec, tr.Position)
		else
			hum:MoveTo(pos)
		end
	elseif kind == "werewolf" then
		-- 웨어울프(설계): 멀면 덮쳐 들고, 붙으면 빠르게 연달아 할퀸다(출혈)
		local bleedHit = function(p)
			if def.bleed and MonsterService.statusPlayer then
				MonsterService.statusPlayer(p, { bleed = def.bleed })
			end
		end
		if d > def.attackRange + 2 and d <= def.lungeRange and now >= (rec.nextLunge or 0) and now >= rec.nextAttack and hasLOS(eye(rec), tr.Position) then
			rec.nextLunge = now + def.lungeCd
			startLunge(rec, target, now)
		elseif d <= def.attackRange and now >= rec.nextAttack then
			startMelee(rec, target, now, bleedHit)
		elseif d > def.attackRange * 0.85 then
			moveToward(rec, tr.Position)
		else
			hum:MoveTo(pos)
		end
	elseif kind == "banshee" then
		-- 밴시: 원한을 품은 대상에게 떠서 다가가 비명(둘레 피해 + 둔화)
		if d <= def.attackRange and now >= rec.nextAttack then
			startWail(rec, now)
		else
			moveToward(rec, tr.Position)
		end
	elseif kind == "deathfiend" then
		-- 데스핀드: 느리게 다가와 칼팔로 벤다. 싸우는 동안 「망자의 부름」으로 땅에서 구울을 불러낸다
		local sm = def.summon
		if sm and now >= (rec.nextSummon or 0) then
			rec.nextSummon = now + sm.cd
			rec.summons = rec.summons or {}
			local alive = 0
			for _, s in rec.summons do
				if not s.dead then
					alive += 1
				end
			end
			for _ = 1, math.min(sm.count, sm.max - alive) do
				local a = math.random() * math.pi * 2
				local spot = pos + Vector3.new(math.cos(a), 0, math.sin(a)) * (4 + math.random() * 4)
				local g = spawnOne(sm.id, spot, rec.group, false)
				if g then
					g.target = target
					table.insert(rec.summons, g)
					Remotes.CombatEvent:FireAllClients({ t = "burst", pos = g.root.Position - Vector3.new(0, 2, 0), r = 2.4, color = Color3.fromRGB(80, 70, 60), dur = 0.5 })
				end
			end
		end
		if d <= def.attackRange and now >= rec.nextAttack then
			startMelee(rec, target, now, nil)
		elseif d > def.attackRange * 0.85 then
			moveToward(rec, tr.Position)
		else
			hum:MoveTo(pos)
		end
	elseif kind == "worm" then
		-- 샌드웜(설계): 모래 속으로 다가와 발밑에서 솟구쳐 문다 → 몇 초 드러나 있다가(이때만 맞는다) 다시 파고든다
		if rec.surfacedUntil then
			if now < rec.surfacedUntil then
				if d <= def.attackRange and now >= rec.nextAttack then
					startMelee(rec, target, now, nil)
				else
					hum:MoveTo(pos)
					faceTowards(rec, tr.Position)
				end
				return
			end
			rec.surfacedUntil = nil
			setSubmerged(rec, true)
			rec.nextEmerge = now + def.emerge.cd
		end
		if d <= def.emerge.trigger and now >= (rec.nextEmerge or 0) and now >= rec.nextAttack then
			startEmerge(rec, now)
		else
			moveToward(rec, tr.Position)
		end
	elseif kind == "deathworm" then
		-- 데쓰웜(설계): 땅에 박힌 채 움직이지 않는다. 가까우면 물고, 가끔 몸통으로 내려찍고, 멀면 모래를 토한다
		hum.WalkSpeed = 0
		hum:MoveTo(pos)
		if def.slam and d <= def.slam.reach * def.scale + def.slam.radius * 0.6 and now >= (rec.nextSlam or 0) and now >= rec.nextAttack then
			faceTowards(rec, tr.Position)
			startSlam(rec, now)
		elseif d <= def.attackRange and now >= rec.nextAttack then
			startMelee(rec, target, now, nil)
		elseif d <= def.shootRange and now >= rec.nextThrow and now >= rec.nextAttack then
			rec.nextThrow = now + def.shootCd
			faceTowards(rec, tr.Position)
			shootArrow(rec, target)
		else
			faceTowards(rec, tr.Position)
		end
	elseif def.suppress and d <= def.suppress.range and now >= (rec.nextSuppress or 0) and now >= rec.nextAttack
		and hasLOS(eye(rec), tr.Position) then
		startSuppress(rec, target, now) -- 스톤골렘 「진압」을 걸고 나서 다가가 친다
	elseif def.slam then
		-- 홉고블린·반달바위곰: 붙으면 근접, 가끔 앞쪽 땅을 내려찍기
		if d <= def.slam.reach * def.scale + def.slam.radius * 0.6 and now >= (rec.nextSlam or 0) and now >= rec.nextAttack then
			faceTowards(rec, tr.Position)
			startSlam(rec, now)
		elseif d <= def.attackRange and now >= rec.nextAttack then
			startMelee(rec, target, now, nil)
		elseif d > def.attackRange * 0.85 then
			moveToward(rec, tr.Position)
		else
			hum:MoveTo(pos)
		end
	else -- ghoul, gnome: 근접
		if d <= def.attackRange and now >= rec.nextAttack then
			startMelee(rec, target, now, nil)
		elseif d > def.attackRange * 0.85 then
			moveToward(rec, tr.Position)
		else
			hum:MoveTo(pos)
		end
	end
end

---------------------------------------------------------------- 정리·시작
function MonsterService.clearAll() -- 훈련장 허수아비는 남긴다
	for model, rec in MonsterService.active do
		if not rec.def.dummy then
			rec.dead = true
			if rec.group then
				rec.group.onWiped = nil
			end
			model:Destroy()
			MonsterService.active[model] = nil
		end
	end
	if folder then
		for _, m in folder:GetChildren() do
			if not MonsterService.active[m] then
				m:Destroy()
			end
		end
	end
end

function MonsterService.start()
	folder = Workspace:FindFirstChild("Monsters") :: Folder
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Monsters"
		folder.Parent = Workspace
	end
	task.spawn(function()
		while true do
			task.wait(0.1)
			local now = os.clock()
			for _, rec in MonsterService.active do
				local ok, err = pcall(step, rec, now)
				if not ok then
					warn("[MonsterService] AI 오류:", err)
				end
			end
		end
	end)
end

return MonsterService
