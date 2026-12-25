-- 몬스터: 생김새·무리·AI(원작 1층 네 종의 행동)·동굴 길찾기·상태 이상·사망 연출·보상
-- 서버가 전부 처리한다. 체력은 rec.hp 가 원본이고 Humanoid.Health 는 표시용.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local UITheme = require(ReplicatedStorage.Shared.Config.UITheme)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local MonsterLevels = require(ReplicatedStorage.Shared.Config.MonsterLevels)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local QuestService = require(script.Parent.QuestService)
local PartyService = require(script.Parent.PartyService)

local MonsterService = {}
MonsterService.active = {} :: { [Model]: any }

-- 다른 서비스가 연결해 주는 함수들 (서로 require 하면 순환이라서)
MonsterService.damagePlayer = nil :: ((Player, number, Vector3, any?) -> ())? -- 4번째: { source = rec } (반사·패링용)
MonsterService.statusPlayer = nil :: ((Player, any) -> ())? -- {poison={dps,dur}, root=초, slow={mult,dur}}
MonsterService.onDamaged = nil :: ((Player?, any, number, boolean) -> ())?
MonsterService.pvpDamage = nil :: ((any, number, Player?, boolean?) -> number?)? -- 12-11 PvP(PvPService)
MonsterService.isHidden = nil :: ((Player) -> boolean)? -- 연막 등
MonsterService.nav = nil :: any -- 동굴(cave): nextPoint / isSafe
MonsterService.activeRange = 150
MonsterService.raidRadius = 110 -- 3등급 레이드: 이 거리 안 인원수만큼 체력(Floor7.RAID_RADIUS)
-- 처치 알림을 받는 함수들: fn(rec, damagers, topPlayer) — 정수·마석 드롭, 업적 등
MonsterService.killListeners = {} :: { (any, { [Player]: number }, Player?) -> () }
MonsterService.spawnHooks = {} :: { (any) -> () } -- 몬스터가 날 때마다(하드 서버 배율, 12-11)
MonsterService.onDummyHit = nil :: ((Player, any, number) -> ())? -- 훈련장 허수아비를 쳤을 때
-- 안전지대 판정을 더하는 함수들: fn(pos) → true 면 몬스터가 건드리지 않는다(3층 마녀의 오두막 등)
MonsterService.safeChecks = {} :: { (Vector3) -> boolean }

local folder: Folder
local mines = {} -- 카니바로 투명 지뢰: { part, owner(rec), radius, dmg, untilT }
local dotTick = false -- 지속 피해(독·화상·출혈)로 들어온 피해인가(프로그맨 「미끈한 점액」은 이건 못 피한다)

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
		if def.trident then -- 세이렌 여왕(원작): 삼지창이 주무기
			local metal = { Material = Enum.Material.Metal }
			piece("Shaft", Vector3.new(0.2, 4.4, 0.2), CFrame.new(1.4, 1.6, -0.7), Color3.fromRGB(110, 150, 160), metal)
			for k = -1, 1 do
				piece("Prong", Vector3.new(0.14, 0.9, 0.14), CFrame.new(1.4 + k * 0.28, 4.1, -0.7), Color3.fromRGB(170, 220, 230), metal)
			end
		end
	elseif def.look == "angel" then
		-- 수호천사·밀라옐(원작: 타이타누스종 천계의 창지기, 신록거창): 흰 옷의 날개 달린 거인 + 빛 고리 + 긴 창(모습은 설계)
		local gold = Color3.fromRGB(250, 214, 120)
		local skin = Color3.fromRGB(236, 220, 196)
		piece("Body", Vector3.new(2.0, 2.6, 1.2), CFrame.new(0, 0.5, 0), c)
		piece("Robe", Vector3.new(2.4, 1.8, 1.6), CFrame.new(0, -1.4, 0), c:Lerp(Color3.new(1, 1, 1), 0.2))
		piece("Belt", Vector3.new(2.1, 0.3, 1.3), CFrame.new(0, -0.6, 0), gold, { Material = Enum.Material.Metal })
		piece("Head", Vector3.new(1.1, 1.2, 1.1), CFrame.new(0, 2.4, 0), skin, ball)
		piece("EyeL", Vector3.new(0.18, 0.12, 0.08), CFrame.new(-0.22, 2.5, -0.53), Color3.fromRGB(255, 246, 200), neonEye)
		piece("EyeR", Vector3.new(0.18, 0.12, 0.08), CFrame.new(0.22, 2.5, -0.53), Color3.fromRGB(255, 246, 200), neonEye)
		piece("Halo", Vector3.new(0.12, 1.5, 1.5), CFrame.new(0, 3.35, 0.1) * CFrame.Angles(0, 0, math.pi / 2), gold,
			{ Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = 0.25 })
		for _, side in { -1, 1 } do
			piece("Wing", Vector3.new(0.15, 3.4, 2.6), CFrame.new(1.6 * side, 1.4, 0.9) * CFrame.Angles(0.2, 0.5 * side, 0.35 * side), Color3.fromRGB(250, 248, 240),
				{ Material = Enum.Material.Neon, Transparency = 0.35 })
			piece("Arm", Vector3.new(0.5, 2.1, 0.5), CFrame.new(1.25 * side, 0.3, -0.1), c)
			piece("Leg", Vector3.new(0.6, 1.2, 0.6), CFrame.new(0.5 * side, -2.6, 0), skin)
		end
		piece("Shaft", Vector3.new(0.2, 0.2, 7.0), CFrame.new(1.3, 0.1, -2.4), Color3.fromRGB(120, 170, 110), { Material = Enum.Material.Wood })
		piece("Tip", Vector3.new(0.14, 1.0, 1.0), CFrame.new(1.3, 0.1, -6.2) * CFrame.Angles(math.pi / 4, 0, 0), gold, { Material = Enum.Material.Neon })
	elseif def.look == "wyvern" then
		-- 와이번·드레이크(설계): 앞다리 대신 날개, 두 다리, 긴 목과 독침 꼬리
		piece("Body", Vector3.new(2.2, 1.8, 3.2), CFrame.new(0, 0.4, 0), c, ball)
		piece("Belly", Vector3.new(1.6, 1.0, 2.4), CFrame.new(0, -0.2, -0.1), c:Lerp(Color3.fromRGB(230, 210, 170), 0.35), ball)
		piece("Neck", Vector3.new(0.9, 0.9, 2.0), CFrame.new(0, 1.2, -2.0) * CFrame.Angles(0.5, 0, 0), c)
		piece("Head", Vector3.new(1.1, 0.9, 1.8), CFrame.new(0, 1.9, -3.2), c)
		piece("Jaw", Vector3.new(0.9, 0.3, 1.4), CFrame.new(0, 1.35, -3.4), dark)
		piece("EyeL", Vector3.new(0.18, 0.18, 0.12), CFrame.new(-0.4, 2.1, -3.7), Color3.fromRGB(255, 200, 60), neonEye)
		piece("EyeR", Vector3.new(0.18, 0.18, 0.12), CFrame.new(0.4, 2.1, -3.7), Color3.fromRGB(255, 200, 60), neonEye)
		for _, side in { -1, 1 } do
			piece("Wing", Vector3.new(4.6, 0.15, 2.6), CFrame.new(3.0 * side, 1.3, 0.2) * CFrame.Angles(0, 0, 0.3 * side), dark)
			piece("WingBone", Vector3.new(4.8, 0.3, 0.3), CFrame.new(3.0 * side, 1.4, -1.0) * CFrame.Angles(0, 0, 0.3 * side), c)
			piece("Leg", Vector3.new(0.6, 1.8, 0.7), CFrame.new(0.8 * side, -1.2, 0.5), dark)
			piece("Horn", Vector3.new(0.2, 0.2, 1.0), CFrame.new(0.35 * side, 2.4, -2.7) * CFrame.Angles(0.6, 0, 0), Color3.fromRGB(220, 210, 180))
		end
		piece("Tail", Vector3.new(0.6, 0.6, 3.8), CFrame.new(0, 0.3, 3.4) * CFrame.Angles(0.15, 0, 0), c)
		piece("Stinger", Vector3.new(0.3, 0.6, 0.8), CFrame.new(0, 0.1, 5.4), Color3.fromRGB(200, 220, 120), { Material = Enum.Material.Neon })
	elseif def.look == "dragon" then
		-- 레드 드래곤(원작 1등급 용족): 네 발 + 큰 날개 + 뿔, 등에 가시(모습은 설계)
		local horn = Color3.fromRGB(60, 40, 36)
		piece("Body", Vector3.new(3.4, 2.6, 5.4), CFrame.new(0, 0.6, 0), c)
		piece("Chest", Vector3.new(2.8, 2.0, 2.0), CFrame.new(0, 0.3, -2.4), c:Lerp(Color3.fromRGB(240, 170, 90), 0.3))
		piece("Neck", Vector3.new(1.4, 1.4, 2.8), CFrame.new(0, 2.0, -3.4) * CFrame.Angles(0.6, 0, 0), c)
		piece("Head", Vector3.new(2.0, 1.5, 2.8), CFrame.new(0, 3.1, -5.0), c)
		piece("Jaw", Vector3.new(1.6, 0.5, 2.2), CFrame.new(0, 2.3, -5.4), dark)
		piece("EyeL", Vector3.new(0.3, 0.25, 0.15), CFrame.new(-0.7, 3.4, -5.9), Color3.fromRGB(255, 220, 80), neonEye)
		piece("EyeR", Vector3.new(0.3, 0.25, 0.15), CFrame.new(0.7, 3.4, -5.9), Color3.fromRGB(255, 220, 80), neonEye)
		for _, side in { -1, 1 } do
			piece("Horn", Vector3.new(0.35, 0.35, 2.4), CFrame.new(0.7 * side, 4.0, -4.0) * CFrame.Angles(0.8, 0.3 * side, 0), horn)
			piece("Wing", Vector3.new(7.0, 0.2, 3.8), CFrame.new(4.6 * side, 2.4, 0.2) * CFrame.Angles(0, 0, 0.35 * side), dark)
			piece("WingBone", Vector3.new(7.2, 0.45, 0.45), CFrame.new(4.6 * side, 2.6, -1.6) * CFrame.Angles(0, 0, 0.35 * side), c)
			piece("LegF", Vector3.new(1.0, 2.6, 1.0), CFrame.new(1.5 * side, -1.6, -1.8), dark)
			piece("LegB", Vector3.new(1.2, 2.6, 1.2), CFrame.new(1.5 * side, -1.6, 1.8), dark)
			piece("Claw", Vector3.new(1.2, 0.4, 1.4), CFrame.new(1.5 * side, -2.9, -2.1), horn)
		end
		for k = 0, 4 do
			piece("Spine", Vector3.new(0.3, 0.9, 0.9), CFrame.new(0, 2.1, -1.8 + k * 1.0) * CFrame.Angles(math.pi / 4, 0, 0), horn)
		end
		piece("Tail", Vector3.new(1.0, 1.0, 3.6), CFrame.new(0, 0.6, 4.4), c)
		piece("Tail2", Vector3.new(0.7, 0.7, 3.2), CFrame.new(0, 0.4, 7.4), dark)
	elseif def.look == "piglet" then
		-- 길티고스(원작: 끔찍한 날개 달린 돼지 새끼, 앞발 손톱을 포크처럼 쓴다): 둥근 몸 + 주둥이 + 박쥐 날개(모습은 설계)
		piece("Body", Vector3.new(2.4, 2.0, 2.8), CFrame.new(0, 0.3, 0), c, ball)
		piece("Head", Vector3.new(1.6, 1.4, 1.5), CFrame.new(0, 1.0, -1.6), c, ball)
		piece("Snout", Vector3.new(0.9, 0.7, 0.5), CFrame.new(0, 0.8, -2.4), c:Lerp(Color3.fromRGB(240, 150, 160), 0.4))
		piece("Maw", Vector3.new(1.0, 0.25, 0.4), CFrame.new(0, 0.35, -2.2), Color3.fromRGB(60, 10, 14), { Material = Enum.Material.Neon })
		piece("EyeL", Vector3.new(0.2, 0.2, 0.1), CFrame.new(-0.4, 1.4, -2.3), Color3.fromRGB(255, 60, 60), neonEye)
		piece("EyeR", Vector3.new(0.2, 0.2, 0.1), CFrame.new(0.4, 1.4, -2.3), Color3.fromRGB(255, 60, 60), neonEye)
		for _, side in { -1, 1 } do
			piece("Wing", Vector3.new(3.4, 0.12, 2.0), CFrame.new(2.2 * side, 1.2, 0.3) * CFrame.Angles(0, 0, 0.35 * side), dark)
			piece("Claw", Vector3.new(0.25, 0.25, 1.4), CFrame.new(0.7 * side, -0.4, -1.8) * CFrame.Angles(-0.3, 0, 0), Color3.fromRGB(220, 210, 190))
			piece("Leg", Vector3.new(0.5, 1.2, 0.5), CFrame.new(0.7 * side, -1.0, 0.7), dark)
		end
	elseif def.look == "shard" then
		-- 원시 정령의 땅 파편(설계): 땅에서 솟은 덩어리 셋. 움직이지 않는다
		local mat = if def.name == "수정 파편" then Enum.Material.Glass else Enum.Material.Slate
		piece("Body", Vector3.new(1.4, 3.2, 1.4), CFrame.new(0, 0.6, 0) * CFrame.Angles(0.1, 0.4, 0.08), c, { Material = mat })
		piece("ShardL", Vector3.new(1.0, 2.2, 1.0), CFrame.new(-1.1, 0.1, 0.3) * CFrame.Angles(0, 0.2, 0.4), c, { Material = mat })
		piece("ShardR", Vector3.new(0.9, 1.8, 0.9), CFrame.new(1.0, -0.1, -0.3) * CFrame.Angles(0.2, 0, -0.45), c, { Material = mat })
	elseif def.look == "circle" then
		-- 천공 마법진(원작 이름): 땅에 빛나는 원 + 떠 있는 결정(모습은 설계). 움직이지 않는다
		piece("Body", Vector3.new(1.0, 2.4, 1.0), CFrame.new(0, 1.0, 0) * CFrame.Angles(0, math.pi / 4, 0), c, { Material = Enum.Material.Neon })
		piece("Disc", Vector3.new(0.2, 8, 8), CFrame.new(0, -0.95, 0) * CFrame.Angles(0, 0, math.pi / 2), c,
			{ Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = 0.45 })
		piece("Ring", Vector3.new(0.15, 4.6, 4.6), CFrame.new(0, 2.8, 0) * CFrame.Angles(0, 0, math.pi / 2), c,
			{ Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = 0.5 })
	elseif def.look == "altar" then
		-- 이교 제단(원작 이름): 검은 돌 제단 + 초록 불(모습은 설계). 움직이지 않는다
		piece("Body", Vector3.new(5.0, 2.0, 3.4), CFrame.new(0, -0.3, 0), c, { Material = Enum.Material.Slate })
		piece("Top", Vector3.new(5.6, 0.4, 4.0), CFrame.new(0, 0.9, 0), dark, { Material = Enum.Material.Slate })
		piece("Skull", Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, 1.55, 0), Color3.fromRGB(214, 206, 186), ball)
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				piece("Flame", Vector3.new(0.4, 0.8, 0.4), CFrame.new(2.2 * sx, 1.5, 1.5 * sz), Color3.fromRGB(120, 240, 160), { Material = Enum.Material.Neon })
			end
		end
	elseif def.look == "cultist" then
		-- 이블루스(설계): 두건 쓴 이교 사제, 얼굴은 어둠 속 초록 눈, 해골 지팡이
		piece("Body", Vector3.new(2.2, 2.4, 1.4), CFrame.new(0, 0.6, 0), c)
		piece("Robe", Vector3.new(2.6, 2.4, 1.9), CFrame.new(0, -1.5, 0), dark)
		piece("Hood", Vector3.new(1.5, 1.6, 1.5), CFrame.new(0, 2.4, 0.05), dark, ball)
		piece("Face", Vector3.new(0.9, 0.9, 0.2), CFrame.new(0, 2.3, -0.62), Color3.fromRGB(8, 8, 10))
		piece("EyeL", Vector3.new(0.2, 0.12, 0.08), CFrame.new(-0.22, 2.4, -0.74), Color3.fromRGB(120, 240, 160), neonEye)
		piece("EyeR", Vector3.new(0.2, 0.12, 0.08), CFrame.new(0.22, 2.4, -0.74), Color3.fromRGB(120, 240, 160), neonEye)
		for _, side in { -1, 1 } do
			piece("Sleeve", Vector3.new(0.7, 2.0, 0.7), CFrame.new(1.4 * side, 0.4, -0.1), c)
		end
		piece("Staff", Vector3.new(0.2, 6.0, 0.2), CFrame.new(1.5, 0.4, -0.6), Color3.fromRGB(60, 50, 44), { Material = Enum.Material.Wood })
		piece("Orb", Vector3.new(0.8, 0.8, 0.8), CFrame.new(1.5, 3.6, -0.6), Color3.fromRGB(120, 240, 160), { Shape = Enum.PartType.Ball, Material = Enum.Material.Neon })
	elseif def.look == "frostlord" then
		-- 서리군주(설계): 얼음 왕관을 쓴 왕, 서리 망토와 얼음 지팡이
		local ice = Color3.fromRGB(180, 236, 255)
		local metal = { Material = Enum.Material.Metal }
		piece("Body", Vector3.new(2.4, 2.8, 1.4), CFrame.new(0, 0.5, 0), c, metal)
		piece("Robe", Vector3.new(2.8, 2.2, 1.9), CFrame.new(0, -1.6, 0), dark)
		piece("Cape", Vector3.new(2.8, 4.4, 0.2), CFrame.new(0, -0.2, 0.9) * CFrame.Angles(0.12, 0, 0), Color3.fromRGB(90, 130, 170))
		piece("Head", Vector3.new(1.2, 1.3, 1.2), CFrame.new(0, 2.5, 0), Color3.fromRGB(200, 220, 236), ball)
		piece("EyeL", Vector3.new(0.18, 0.12, 0.08), CFrame.new(-0.24, 2.6, -0.58), ice, neonEye)
		piece("EyeR", Vector3.new(0.18, 0.12, 0.08), CFrame.new(0.24, 2.6, -0.58), ice, neonEye)
		for k = 0, 4 do
			local a = k / 5 * math.pi * 2
			piece("Crown", Vector3.new(0.22, 0.8, 0.22), CFrame.new(math.cos(a) * 0.5, 3.35, math.sin(a) * 0.5), ice, { Material = Enum.Material.Neon })
		end
		for _, side in { -1, 1 } do
			piece("Pauldron", Vector3.new(1.1, 0.6, 1.3), CFrame.new(1.4 * side, 1.6, 0), ice, { Material = Enum.Material.Glass, Transparency = 0.2 })
			piece("Arm", Vector3.new(0.6, 2.1, 0.6), CFrame.new(1.4 * side, 0.2, -0.1), c, metal)
		end
		piece("Staff", Vector3.new(0.22, 6.2, 0.22), CFrame.new(1.6, 0.4, -0.6), ice, { Material = Enum.Material.Glass })
		piece("Shard", Vector3.new(0.6, 1.4, 0.6), CFrame.new(1.6, 3.9, -0.6) * CFrame.Angles(0, math.pi / 4, 0), ice, { Material = Enum.Material.Neon })
	elseif def.look == "thunder" then
		-- 기가제르오스(원작: 온몸에 전기가 흐르는 것처럼 빛으로 이뤄진 거대한 인간형 — 천둥 거인). 형태만
		local glowy = { Material = Enum.Material.Neon, Transparency = 0.15 }
		local core = Color3.fromRGB(230, 245, 255)
		piece("Body", Vector3.new(2.4, 2.8, 1.4), CFrame.new(0, 0.6, 0), c, glowy)
		piece("Core", Vector3.new(1.0, 1.0, 0.4), CFrame.new(0, 1.0, -0.75), core, { Material = Enum.Material.Neon })
		piece("Hip", Vector3.new(2.0, 1.0, 1.2), CFrame.new(0, -1.2, 0), c, glowy)
		piece("Head", Vector3.new(1.2, 1.4, 1.2), CFrame.new(0, 2.7, 0), c, glowy)
		piece("EyeL", Vector3.new(0.3, 0.12, 0.08), CFrame.new(-0.26, 2.8, -0.62), core, neonEye)
		piece("EyeR", Vector3.new(0.3, 0.12, 0.08), CFrame.new(0.26, 2.8, -0.62), core, neonEye)
		for _, side in { -1, 1 } do
			piece("Arm", Vector3.new(0.7, 2.6, 0.7), CFrame.new(1.6 * side, 0.4, 0) * CFrame.Angles(0, 0, -0.15 * side), c, glowy)
			piece("Fist", Vector3.new(0.9, 0.9, 0.9), CFrame.new(1.8 * side, -1.1, 0), core, { Material = Enum.Material.Neon })
			piece("Leg", Vector3.new(0.8, 2.0, 0.8), CFrame.new(0.6 * side, -2.6, 0), c, glowy)
			piece("Bolt", Vector3.new(0.12, 1.6, 0.12), CFrame.new(1.2 * side, 2.2, 0.3) * CFrame.Angles(0, 0, 0.6 * side), core, { Material = Enum.Material.Neon })
		end
	elseif def.look == "rat" then
		-- 해골쥐: 뼈만 남은 쥐
		piece("Body", Vector3.new(1.0, 0.8, 1.8), CFrame.new(0, -0.4, 0), c, ball)
		piece("Head", Vector3.new(0.7, 0.6, 0.9), CFrame.new(0, -0.3, -1.1), c, ball)
		piece("EyeL", Vector3.new(0.12, 0.12, 0.08), CFrame.new(-0.15, -0.2, -1.5), Color3.fromRGB(10, 10, 10))
		piece("EyeR", Vector3.new(0.12, 0.12, 0.08), CFrame.new(0.15, -0.2, -1.5), Color3.fromRGB(10, 10, 10))
		piece("Tail", Vector3.new(0.1, 0.1, 1.6), CFrame.new(0, -0.5, 1.6), c)
	elseif def.look == "slime" then
		-- 슬라임(1층 균열 녹색 탄광, 원작: 초록색 점액질 형태 · 킹 슬라임 「뀨이이잇」): 반투명 덩어리 + 눈 둘(모습은 설계)
		piece("Body", Vector3.new(2.6, 2.0, 2.6), CFrame.new(0, -0.6, 0), c, { Shape = Enum.PartType.Ball, Material = Enum.Material.Glass, Transparency = 0.25 })
		piece("Core", Vector3.new(1.0, 1.0, 1.0), CFrame.new(0, -0.5, 0.1), dark, ball)
		piece("EyeL", Vector3.new(0.3, 0.3, 0.2), CFrame.new(-0.45, -0.1, -1.15), Color3.fromRGB(20, 20, 20), ball)
		piece("EyeR", Vector3.new(0.3, 0.3, 0.2), CFrame.new(0.45, -0.1, -1.15), Color3.fromRGB(20, 20, 20), ball)
		if def.boss then
			piece("Crown", Vector3.new(1.2, 0.5, 1.2), CFrame.new(0, 0.55, 0), Color3.fromRGB(230, 200, 80), { Material = Enum.Material.Metal })
		end
	elseif def.look == "chest" then
		-- 미믹(원작: 뒹굴거리는 상자 형태): 나무 상자 + 벌린 뚜껑 + 이빨·혀(모습은 설계)
		local wood = { Material = Enum.Material.WoodPlanks }
		piece("Body", Vector3.new(2.6, 1.6, 1.8), CFrame.new(0, -0.6, 0), c, wood)
		piece("Lid", Vector3.new(2.7, 0.5, 1.9), CFrame.new(0, 0.6, 0.35) * CFrame.Angles(math.rad(-35), 0, 0), dark, wood)
		piece("Band", Vector3.new(2.75, 0.25, 1.85), CFrame.new(0, -0.2, 0), Color3.fromRGB(200, 170, 80), { Material = Enum.Material.Metal })
		for k = -2, 2 do
			piece("Tooth", Vector3.new(0.25, 0.35, 0.25), CFrame.new(k * 0.5, 0.25, -0.8), Color3.fromRGB(240, 236, 220))
		end
		piece("Tongue", Vector3.new(0.8, 0.2, 1.4), CFrame.new(0, -0.05, -1.2) * CFrame.Angles(math.rad(-20), 0, 0), Color3.fromRGB(200, 60, 80))
		piece("EyeL", Vector3.new(0.3, 0.3, 0.2), CFrame.new(-0.6, 0.75, -0.55), Color3.fromRGB(255, 220, 90), neonEye)
		piece("EyeR", Vector3.new(0.3, 0.3, 0.2), CFrame.new(0.6, 0.75, -0.55), Color3.fromRGB(255, 220, 90), neonEye)
	elseif def.look == "eye" then
		-- 떠 있는 눈(1층 균열 수호자의 눈 · 5층 영혼지기 하우시엘 「눈깔 형태의 거대한 마석」, 원작): 공 + 홍채 + 둘레 고리(모습은 설계)
		piece("Body", Vector3.new(2.4, 2.4, 2.4), CFrame.new(0, 0.8, 0), c, { Shape = Enum.PartType.Ball, Material = Enum.Material.Glass, Transparency = 0.1 })
		piece("Iris", Vector3.new(1.1, 1.1, 0.4), CFrame.new(0, 0.8, -1.05), dark, { Shape = Enum.PartType.Ball, Material = Enum.Material.Neon })
		piece("Pupil", Vector3.new(0.5, 0.5, 0.2), CFrame.new(0, 0.8, -1.25), Color3.fromRGB(10, 10, 14), ball)
		piece("Ring", Vector3.new(0.15, 3.4, 3.4), CFrame.new(0, 0.8, 0) * CFrame.Angles(0, 0, math.pi / 2), c, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = 0.5 })
	elseif def.look == "imugi" then
		-- 벨라리오스(원작): 동양계의 용, 이무기를 떠올리게 하는 모습. 굽이치는 긴 몸 + 뿔·수염 머리 + 짧은 네 발(모습은 설계)
		local scale = { Material = Enum.Material.SmoothPlastic }
		local segs = { { 0, 1.2, -1.6, 2.6 }, { 1.0, 0.9, 0.6, 2.5 }, { -0.4, 0.6, 2.6, 2.3 }, { -1.3, 0.4, 4.6, 2.1 }, { -0.4, 0.3, 6.5, 1.8 }, { 0.9, 0.2, 8.2, 1.5 }, { 1.5, 0.1, 9.7, 1.1 } }
		for k, sg in segs do
			piece(if k == 1 then "Body" else "Seg", Vector3.new(sg[4], sg[4], sg[4] * 1.3), CFrame.new(sg[1], sg[2], sg[3]), if k % 2 == 0 then dark else c, ball)
			piece("Fin", Vector3.new(0.15, sg[4] * 0.5, sg[4] * 0.8), CFrame.new(sg[1], sg[2] + sg[4] * 0.55, sg[3]), Color3.fromRGB(200, 60, 50), scale)
		end
		piece("Head", Vector3.new(2.0, 1.6, 2.8), CFrame.new(0, 2.0, -3.6), c, scale)
		piece("Snout", Vector3.new(1.4, 0.9, 1.6), CFrame.new(0, 1.7, -5.2), c, scale)
		piece("Jaw", Vector3.new(1.3, 0.4, 2.2), CFrame.new(0, 1.1, -4.8), dark)
		piece("EyeL", Vector3.new(0.35, 0.35, 0.2), CFrame.new(-0.75, 2.4, -4.4), Color3.fromRGB(255, 200, 60), neonEye)
		piece("EyeR", Vector3.new(0.35, 0.35, 0.2), CFrame.new(0.75, 2.4, -4.4), Color3.fromRGB(255, 200, 60), neonEye)
		for _, side in { -1, 1 } do
			piece("Horn", Vector3.new(0.25, 0.25, 2.4), CFrame.new(0.6 * side, 3.0, -2.6) * CFrame.Angles(0.7, 0.25 * side, 0), Color3.fromRGB(220, 210, 180))
			piece("Whisker", Vector3.new(0.1, 0.1, 3.2), CFrame.new(0.7 * side, 1.6, -6.4) * CFrame.Angles(-0.3, 0.6 * side, 0), Color3.fromRGB(230, 220, 190))
			piece("LegF", Vector3.new(0.6, 1.6, 0.6), CFrame.new(1.3 * side, -0.4, -1.2), dark)
			piece("LegB", Vector3.new(0.6, 1.4, 0.6), CFrame.new(1.1 * side, -0.6, 4.4), dark)
		end
	elseif def.look == "turtle" then
		-- 서리불꽃 거북(원작: 거북형 야수종). 둥근 등딱지 + 얼음 결정, 머리·네 다리(모습은 설계)
		piece("Body", Vector3.new(3.2, 1.8, 3.8), CFrame.new(0, -0.1, 0), c, ball)
		piece("Shell", Vector3.new(3.6, 2.2, 4.2), CFrame.new(0, 0.4, 0.1), dark, ball)
		for k = 1, 5 do
			local a = k / 5 * math.pi * 2
			piece("Crystal", Vector3.new(0.5, 1.4, 0.5), CFrame.new(math.cos(a) * 0.9, 1.6, math.sin(a) * 1.0) * CFrame.Angles(math.sin(a) * 0.4, 0, math.cos(a) * 0.4),
				Color3.fromRGB(160, 220, 255), { Material = Enum.Material.Neon, Transparency = 0.2 })
		end
		piece("Head", Vector3.new(1.2, 1.0, 1.4), CFrame.new(0, 0.1, -2.5), c, ball)
		piece("EyeL", Vector3.new(0.18, 0.18, 0.12), CFrame.new(-0.35, 0.3, -3.1), Color3.fromRGB(120, 200, 255), neonEye)
		piece("EyeR", Vector3.new(0.18, 0.18, 0.12), CFrame.new(0.35, 0.3, -3.1), Color3.fromRGB(120, 200, 255), neonEye)
		for _, side in { -1, 1 } do
			piece("LegF", Vector3.new(0.8, 1.0, 0.8), CFrame.new(1.4 * side, -0.9, -1.2), c)
			piece("LegB", Vector3.new(0.8, 1.0, 0.8), CFrame.new(1.4 * side, -0.9, 1.3), c)
		end
		piece("Tail", Vector3.new(0.4, 0.4, 0.9), CFrame.new(0, -0.3, 2.3), c)
	elseif def.look == "crayfish" then
		-- 스터렙: 대형견 크기의 가재 괴물(원작). 납작한 껍질 몸통 + 마디 꼬리 + 큰 집게 둘(모습은 설계)
		local shell = { Material = Enum.Material.SmoothPlastic }
		piece("Body", Vector3.new(1.8, 1.0, 2.2), CFrame.new(0, -0.3, -0.2), c, shell)
		piece("Head", Vector3.new(1.3, 0.8, 1.0), CFrame.new(0, -0.2, -1.7), c, shell)
		piece("EyeL", Vector3.new(0.18, 0.18, 0.18), CFrame.new(-0.35, 0.3, -2.1), Color3.fromRGB(20, 20, 20), ball)
		piece("EyeR", Vector3.new(0.18, 0.18, 0.18), CFrame.new(0.35, 0.3, -2.1), Color3.fromRGB(20, 20, 20), ball)
		for k, z in { 1.2, 1.9, 2.5 } do
			piece("Tail" .. k, Vector3.new(1.4 - k * 0.25, 0.7, 0.7), CFrame.new(0, -0.45, z), c, shell)
		end
		piece("TailFan", Vector3.new(1.4, 0.15, 0.7), CFrame.new(0, -0.6, 3.1), dark)
		for _, side in { -1, 1 } do
			piece("Antenna", Vector3.new(0.08, 0.08, 2.2), CFrame.new(0.3 * side, 0.1, -3.0) * CFrame.Angles(0.25, 0.25 * side, 0), dark)
			piece("ArmA", Vector3.new(0.35, 0.35, 1.2), CFrame.new(1.0 * side, -0.3, -2.0) * CFrame.Angles(0, -0.4 * side, 0), c)
			piece("Claw", Vector3.new(0.7, 0.45, 1.3), CFrame.new(1.35 * side, -0.25, -2.9), c, shell)
			piece("ClawTip", Vector3.new(0.25, 0.3, 0.7), CFrame.new(1.15 * side, -0.25, -3.65), dark)
			for _, z in { -0.8, 0, 0.8 } do
				piece("Leg", Vector3.new(0.9, 0.15, 0.15), CFrame.new(1.15 * side, -0.75, z) * CFrame.Angles(0, 0, -0.5 * side), dark)
			end
		end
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
	elseif def.look == "lizard" then
		-- 리자드맨(설계): 두 발로 선 도마뱀 전사, 긴 꼬리와 등 볏. 척후병은 등에 투창 묶음
		local wood = { Material = Enum.Material.Wood }
		local metal = { Material = Enum.Material.Metal }
		piece("Body", Vector3.new(1.6, 2.2, 1.2), CFrame.new(0, 0.2, 0), c)
		piece("Belly", Vector3.new(1.1, 1.7, 0.2), CFrame.new(0, 0.1, -0.62), c:Lerp(Color3.fromRGB(220, 210, 160), 0.45))
		piece("Head", Vector3.new(1.0, 0.9, 1.6), CFrame.new(0, 1.75, -0.5), c)
		piece("Jaw", Vector3.new(0.8, 0.3, 1.3), CFrame.new(0, 1.3, -0.75), dark)
		piece("Crest", Vector3.new(0.15, 0.7, 1.6), CFrame.new(0, 2.3, 0), dark)
		piece("EyeL", Vector3.new(0.2, 0.2, 0.15), CFrame.new(-0.38, 1.95, -1.05), Color3.fromRGB(255, 220, 70), neonEye)
		piece("EyeR", Vector3.new(0.2, 0.2, 0.15), CFrame.new(0.38, 1.95, -1.05), Color3.fromRGB(255, 220, 70), neonEye)
		piece("Tail", Vector3.new(0.6, 0.6, 2.6), CFrame.new(0, -0.7, 1.6) * CFrame.Angles(0.45, 0, 0), c)
		piece("TailTip", Vector3.new(0.35, 0.35, 1.4), CFrame.new(0, -1.35, 2.9) * CFrame.Angles(0.6, 0, 0), dark)
		for _, side in { -1, 1 } do
			piece("Arm", Vector3.new(0.45, 1.8, 0.45), CFrame.new(1.0 * side, 0, -0.2) * CFrame.Angles(0.3, 0, 0), c)
			piece("Leg", Vector3.new(0.6, 1.4, 0.7), CFrame.new(0.45 * side, -1.5, 0.1), dark)
		end
		if def.gear == "javelin" then
			piece("Quiver", Vector3.new(0.5, 1.6, 0.5), CFrame.new(0, 0.6, 0.75) * CFrame.Angles(0, 0, 0.4), Color3.fromRGB(90, 66, 44), wood)
			for k = -1, 1 do
				piece("Javelin", Vector3.new(0.1, 2.6, 0.1), CFrame.new(0.25 * k, 1.4, 0.8) * CFrame.Angles(0, 0, 0.4), Color3.fromRGB(150, 120, 80), wood)
			end
			piece("Shaft", Vector3.new(0.12, 0.12, 3.2), CFrame.new(1.05, 0.4, -1.0), Color3.fromRGB(130, 100, 64), wood)
			piece("Tip", Vector3.new(0.2, 0.2, 0.6), CFrame.new(1.05, 0.4, -2.85), Color3.fromRGB(170, 170, 160), metal)
		else
			piece("Shaft", Vector3.new(0.14, 0.14, 5), CFrame.new(1.05, 0, -1.8), Color3.fromRGB(110, 84, 56), wood)
			piece("Tip", Vector3.new(0.24, 0.24, 0.8), CFrame.new(1.05, 0, -4.6), Color3.fromRGB(150, 150, 146), metal)
		end
	elseif def.look == "frog" then
		-- 프로그맨(원작: 개구리를 닮은 이족 보행): 둥근 배, 넓적한 머리, 툭 튀어나온 눈, 손끝 빨판. 주술사는 지팡이
		piece("Body", Vector3.new(2.0, 1.8, 1.7), CFrame.new(0, 0, 0), c, ball)
		piece("Belly", Vector3.new(1.5, 1.3, 0.4), CFrame.new(0, -0.1, -0.72), c:Lerp(Color3.fromRGB(200, 196, 150), 0.5), ball)
		piece("Head", Vector3.new(1.9, 0.9, 1.6), CFrame.new(0, 1.15, -0.2), c)
		piece("Mouth", Vector3.new(1.6, 0.12, 0.2), CFrame.new(0, 0.85, -1.0), Color3.fromRGB(40, 22, 22))
		for _, side in { -1, 1 } do
			piece("EyeBulge", Vector3.new(0.6, 0.6, 0.6), CFrame.new(0.6 * side, 1.7, -0.5), c, ball)
			piece("Eye", Vector3.new(0.3, 0.3, 0.15), CFrame.new(0.6 * side, 1.75, -0.8), Color3.fromRGB(230, 200, 60), neonEye)
			piece("Thigh", Vector3.new(0.6, 0.6, 1.4), CFrame.new(0.7 * side, -0.9, 0.2) * CFrame.Angles(0.6, 0, 0), dark)
			piece("Foot", Vector3.new(0.8, 0.2, 1.2), CFrame.new(0.75 * side, -1.55, -0.3), dark)
			piece("Arm", Vector3.new(0.4, 1.4, 0.4), CFrame.new(1.1 * side, 0.1, -0.3), c)
			piece("Pad", Vector3.new(0.35, 0.35, 0.35), CFrame.new(1.1 * side, -0.65, -0.45), Color3.fromRGB(196, 186, 140), ball)
		end
		piece("Slime", Vector3.new(2.1, 1.9, 1.8), CFrame.new(0, 0, 0), Color3.fromRGB(180, 220, 160), { Shape = Enum.PartType.Ball, Transparency = 0.8, Reflectance = 0.3 })
		if def.gear == "staff" then
			piece("Staff", Vector3.new(0.18, 4.2, 0.18), CFrame.new(-1.25, 0.6, -0.4), Color3.fromRGB(90, 70, 50), { Material = Enum.Material.Wood })
			piece("Orb", Vector3.new(0.6, 0.6, 0.6), CFrame.new(-1.25, 2.8, -0.4), def.bolt or Color3.fromRGB(120, 200, 90), neonEye)
		end
	elseif def.look == "wormstone" then
		-- 웜스톤(설계): 돌껍질을 두른 벌레, 몸에 서리가 낀다(원작: 상태 이상 「저체온증」)
		local rock = { Material = Enum.Material.Slate }
		for k = 0, 4 do
			local d = 1.9 - 0.15 * k
			piece(if k == 0 then "Body" else "Seg", Vector3.new(d, d, d), CFrame.new(0, -0.3 + (if k == 0 then 0.3 else 0), -1.4 + k * 1.15), if k % 2 == 0 then c else dark, ball)
			piece("Plate", Vector3.new(d * 0.9, 0.4, d * 0.7), CFrame.new(0, 0.45 - 0.05 * k, -1.4 + k * 1.15), dark, rock)
		end
		piece("Head", Vector3.new(1.6, 1.4, 1.3), CFrame.new(0, 0.3, -2.4), c, rock)
		piece("Mouth", Vector3.new(1.0, 0.6, 0.2), CFrame.new(0, 0.1, -3.05), Color3.fromRGB(24, 30, 40))
		piece("EyeL", Vector3.new(0.22, 0.22, 0.12), CFrame.new(-0.4, 0.65, -3.0), Color3.fromRGB(170, 220, 255), neonEye)
		piece("EyeR", Vector3.new(0.22, 0.22, 0.12), CFrame.new(0.4, 0.65, -3.0), Color3.fromRGB(170, 220, 255), neonEye)
		piece("Frost", Vector3.new(2.4, 0.2, 6.2), CFrame.new(0, -1.15, -0.2), Color3.fromRGB(210, 230, 240), { Material = Enum.Material.Ice, Transparency = 0.35 })
	elseif def.look == "falcon" then
		-- 아이언팔콘(설계): 쇠 깃털 매. 땅에서 떠서 날다가 내리꽂는다
		local metal = { Material = Enum.Material.Metal }
		piece("Hover", Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, -4.2, 0), c, { Transparency = 1 })
		piece("Body", Vector3.new(1.4, 1.3, 2.2), CFrame.new(0, 0.6, 0), c, { Shape = Enum.PartType.Ball, Material = Enum.Material.Metal })
		piece("Head", Vector3.new(0.8, 0.8, 0.9), CFrame.new(0, 1.2, -1.1), c, { Shape = Enum.PartType.Ball, Material = Enum.Material.Metal })
		piece("Beak", Vector3.new(0.25, 0.3, 0.6), CFrame.new(0, 1.05, -1.65) * CFrame.Angles(0.4, 0, 0), Color3.fromRGB(210, 190, 90))
		piece("EyeL", Vector3.new(0.14, 0.14, 0.1), CFrame.new(-0.25, 1.3, -1.45), Color3.fromRGB(255, 140, 60), neonEye)
		piece("EyeR", Vector3.new(0.14, 0.14, 0.1), CFrame.new(0.25, 1.3, -1.45), Color3.fromRGB(255, 140, 60), neonEye)
		piece("WingL", Vector3.new(3.6, 0.15, 1.4), CFrame.new(-2.3, 0.9, 0) * CFrame.Angles(0, 0, 0.25), dark, metal)
		piece("WingR", Vector3.new(3.6, 0.15, 1.4), CFrame.new(2.3, 0.9, 0) * CFrame.Angles(0, 0, -0.25), dark, metal)
		piece("Tail", Vector3.new(0.9, 0.12, 1.4), CFrame.new(0, 0.6, 1.6), dark, metal)
		piece("TalonL", Vector3.new(0.2, 0.6, 0.2), CFrame.new(-0.3, -0.2, 0.1), Color3.fromRGB(200, 190, 150))
		piece("TalonR", Vector3.new(0.2, 0.6, 0.2), CFrame.new(0.3, -0.2, 0.1), Color3.fromRGB(200, 190, 150))
	elseif def.look == "nameless" then
		-- 무명 조각상(12-25 임시 모양 — 몬스터 3D 때 바꿈): 목이 부러진 사람 크기 석상, 긴 옷자락
		local rock = { Material = Enum.Material.Basalt }
		piece("Body", Vector3.new(1.7, 2.2, 1.0), CFrame.new(0, 0.5, 0), c, rock)
		piece("Shoulders", Vector3.new(2.4, 0.6, 1.1), CFrame.new(0, 1.55, 0), c, rock)
		piece("Neck", Vector3.new(0.6, 0.5, 0.6), CFrame.new(0, 2.05, 0) * CFrame.Angles(0.2, 0.4, 0.15), dark, rock)
		piece("Robe", Vector3.new(2.0, 2.0, 1.4), CFrame.new(0, -1.5, 0), c:Lerp(Color3.new(0, 0, 0), 0.06), rock)
		piece("Fold", Vector3.new(0.5, 2.9, 0.3), CFrame.new(0.25, -0.7, -0.66) * CFrame.Angles(0, 0, 0.12), dark, rock)
		for _, side in { -1, 1 } do
			piece("Sleeve", Vector3.new(0.75, 2.0, 0.8), CFrame.new(1.3 * side, 0.5, -0.15) * CFrame.Angles(0.25, 0, 0.08 * side), c, rock)
			piece("Fist", Vector3.new(0.55, 0.6, 0.55), CFrame.new(1.35 * side, -0.7, -0.5), dark, rock)
		end
	elseif def.look == "steelguard" then
		-- 강철언덕 수호병(설계): 강철 갑주 병사, 큰 방패와 창. 눈구멍만 푸르게 빛난다
		local metal = { Material = Enum.Material.Metal }
		piece("Body", Vector3.new(2.0, 2.4, 1.3), CFrame.new(0, 0.3, 0), c, metal)
		piece("Helm", Vector3.new(1.1, 1.2, 1.1), CFrame.new(0, 1.95, 0), c, metal)
		piece("Visor", Vector3.new(0.8, 0.12, 0.1), CFrame.new(0, 2.0, -0.56), Color3.fromRGB(120, 200, 255), neonEye)
		for _, side in { -1, 1 } do
			piece("Pauldron", Vector3.new(1.0, 0.6, 1.2), CFrame.new(1.25 * side, 1.4, 0), dark, metal)
			piece("Arm", Vector3.new(0.55, 1.9, 0.55), CFrame.new(1.25 * side, 0, -0.1), dark, metal)
			piece("Leg", Vector3.new(0.7, 1.6, 0.8), CFrame.new(0.5 * side, -1.7, 0), dark, metal)
		end
		piece("Shield", Vector3.new(1.8, 2.6, 0.25), CFrame.new(-0.75, 0.2, -0.9), dark, metal)
		piece("ShieldRim", Vector3.new(0.3, 2.7, 0.3), CFrame.new(-0.75, 0.2, -1.05), Color3.fromRGB(150, 156, 166), metal)
		piece("Shaft", Vector3.new(0.16, 0.16, 5.6), CFrame.new(1.3, 0.1, -1.8), Color3.fromRGB(70, 64, 60), metal)
		piece("Tip", Vector3.new(0.12, 1.0, 1.0), CFrame.new(1.3, 0.1, -4.7) * CFrame.Angles(math.pi / 4, 0, 0), Color3.fromRGB(170, 176, 186), metal)
	elseif def.look == "iantro" then
		-- 아이안트로(설계): 녹슨 쇳빛 거구, 무리 지어 다닌다. 등 뒤에 매단 쇳덩이 추(원작 액티브 「균형추」에서 따옴)
		local iron = { Material = Enum.Material.CorrodedMetal }
		piece("Body", Vector3.new(3.0, 2.8, 2.0), CFrame.new(0, 0.4, 0), c, iron)
		piece("Hump", Vector3.new(2.4, 1.2, 1.6), CFrame.new(0, 1.7, 0.4), dark, iron)
		piece("Head", Vector3.new(1.1, 1.0, 1.1), CFrame.new(0, 1.9, -0.95), c, iron)
		piece("EyeL", Vector3.new(0.2, 0.14, 0.1), CFrame.new(-0.25, 2.0, -1.52), Color3.fromRGB(255, 150, 60), neonEye)
		piece("EyeR", Vector3.new(0.2, 0.14, 0.1), CFrame.new(0.25, 2.0, -1.52), Color3.fromRGB(255, 150, 60), neonEye)
		for _, side in { -1, 1 } do
			piece("Arm", Vector3.new(1.0, 2.8, 1.0), CFrame.new(1.9 * side, -0.4, -0.3), c, iron)
			piece("Fist", Vector3.new(1.4, 1.2, 1.4), CFrame.new(1.95 * side, -2.0, -0.4), dark, iron)
			piece("Leg", Vector3.new(1.0, 1.5, 1.1), CFrame.new(0.75 * side, -1.7, 0.1), dark, iron)
		end
		piece("Chain", Vector3.new(0.14, 1.4, 0.14), CFrame.new(0, 0.2, 1.25), Color3.fromRGB(70, 66, 62), { Material = Enum.Material.Metal })
		piece("Weight", Vector3.new(1.0, 1.0, 1.0), CFrame.new(0, -0.8, 1.3), Color3.fromRGB(56, 54, 52), { Shape = Enum.PartType.Ball, Material = Enum.Material.Metal })
	elseif def.look == "orc" then
		-- 오크(설계): 초록 피부 거구, 아래 송곳니. 장비로 전사·궁수·주술사·대전사를 나눈다. 영웅은 붉은 망토와 뿔 투구
		local wood = { Material = Enum.Material.Wood }
		local metal = { Material = Enum.Material.Metal }
		piece("Body", Vector3.new(2.2, 2.4, 1.4), CFrame.new(0, 0.3, 0), c)
		piece("Belt", Vector3.new(2.3, 0.5, 1.5), CFrame.new(0, -0.7, 0), Color3.fromRGB(70, 52, 36))
		piece("Loin", Vector3.new(1.4, 1.0, 0.15), CFrame.new(0, -1.2, -0.72), Color3.fromRGB(88, 66, 44), { Material = Enum.Material.Fabric })
		piece("Head", Vector3.new(1.3, 1.2, 1.3), CFrame.new(0, 1.95, -0.1), c)
		piece("Jaw", Vector3.new(1.1, 0.45, 0.6), CFrame.new(0, 1.55, -0.55), dark)
		piece("EyeL", Vector3.new(0.2, 0.16, 0.1), CFrame.new(-0.3, 2.1, -0.76), Color3.fromRGB(255, 80, 60), neonEye)
		piece("EyeR", Vector3.new(0.2, 0.16, 0.1), CFrame.new(0.3, 2.1, -0.76), Color3.fromRGB(255, 80, 60), neonEye)
		for _, side in { -1, 1 } do
			piece("Tusk", Vector3.new(0.14, 0.45, 0.14), CFrame.new(0.35 * side, 1.85, -0.85), Color3.fromRGB(236, 226, 200))
			piece("Ear", Vector3.new(0.2, 0.4, 0.6), CFrame.new(0.72 * side, 2.05, 0) * CFrame.Angles(0, 0, -0.6 * side), c)
			piece("Arm", Vector3.new(0.65, 2.0, 0.65), CFrame.new(1.45 * side, 0.1, -0.1), c)
			piece("Leg", Vector3.new(0.75, 1.5, 0.85), CFrame.new(0.55 * side, -1.7, 0), dark)
		end
		piece("Pauldron", Vector3.new(0.9, 0.5, 1.0), CFrame.new(-1.45, 1.25, 0), Color3.fromRGB(90, 70, 50))
		local gear = def.gear
		if gear == "bow" then
			piece("BowArm", Vector3.new(0.18, 2.8, 0.18), CFrame.new(-1.45, 0.3, -0.7), Color3.fromRGB(100, 72, 44), wood)
			piece("String", Vector3.new(0.05, 2.6, 0.05), CFrame.new(-1.45, 0.3, -0.35), Color3.fromRGB(210, 200, 170))
			piece("Quiver", Vector3.new(0.5, 1.6, 0.5), CFrame.new(0.4, 0.8, 0.8) * CFrame.Angles(0, 0, -0.35), Color3.fromRGB(80, 58, 40), wood)
		elseif gear == "staff" then
			piece("Staff", Vector3.new(0.22, 4.4, 0.22), CFrame.new(1.45, 0.8, -0.5), Color3.fromRGB(86, 64, 44), wood)
			piece("Skull", Vector3.new(0.6, 0.6, 0.6), CFrame.new(1.45, 3.1, -0.5), Color3.fromRGB(226, 220, 200), ball)
			piece("Glow", Vector3.new(0.3, 0.3, 0.3), CFrame.new(1.45, 3.1, -0.82), def.bolt or Color3.fromRGB(230, 110, 50), neonEye)
			piece("Hood", Vector3.new(1.5, 0.6, 1.5), CFrame.new(0, 2.55, 0), Color3.fromRGB(70, 56, 46), { Material = Enum.Material.Fabric })
		elseif gear == "greataxe" then
			piece("Haft", Vector3.new(0.26, 0.26, 3.8), CFrame.new(1.45, -0.2, -1.5), Color3.fromRGB(86, 62, 42), wood)
			piece("BladeU", Vector3.new(0.14, 1.6, 1.3), CFrame.new(1.45, 0.55, -3.1), Color3.fromRGB(130, 132, 128), metal)
			piece("BladeD", Vector3.new(0.14, 1.6, 1.3), CFrame.new(1.45, -0.95, -3.1), Color3.fromRGB(130, 132, 128), metal)
		elseif gear == "greatsword" then
			piece("Blade", Vector3.new(0.25, 0.55, 5.2), CFrame.new(1.45, -0.2, -3.0), Color3.fromRGB(150, 150, 146), metal)
			piece("Guard", Vector3.new(0.3, 1.3, 0.3), CFrame.new(1.45, -0.2, -0.4), Color3.fromRGB(110, 90, 50), metal)
		elseif gear == "spear" then
			piece("Shaft", Vector3.new(0.2, 0.2, 6.5), CFrame.new(1.45, -0.1, -2.2), Color3.fromRGB(96, 70, 46), wood)
			piece("Tip", Vector3.new(0.3, 0.3, 1.2), CFrame.new(1.45, -0.1, -5.9), Color3.fromRGB(160, 160, 156), metal)
		else -- axe
			piece("Haft", Vector3.new(0.2, 0.2, 2.8), CFrame.new(1.45, -0.3, -1.2), Color3.fromRGB(92, 66, 44), wood)
			piece("Blade", Vector3.new(0.12, 1.2, 0.9), CFrame.new(1.45, -0.3, -2.5), Color3.fromRGB(126, 128, 124), metal)
		end
		if def.hero then
			piece("Cape", Vector3.new(2.2, 3.0, 0.15), CFrame.new(0, 0.2, 0.8), Color3.fromRGB(140, 40, 36), { Material = Enum.Material.Fabric })
			piece("Helm", Vector3.new(1.45, 0.55, 1.45), CFrame.new(0, 2.6, -0.1), Color3.fromRGB(176, 146, 80), metal)
			piece("HornL", Vector3.new(0.25, 1.1, 0.25), CFrame.new(-0.7, 3.1, -0.1) * CFrame.Angles(0, 0, 0.5), Color3.fromRGB(230, 220, 196))
			piece("HornR", Vector3.new(0.25, 1.1, 0.25), CFrame.new(0.7, 3.1, -0.1) * CFrame.Angles(0, 0, -0.5), Color3.fromRGB(230, 220, 196))
		end
	elseif def.look == "halftroll" then
		-- 하프 트롤(원작: 인간과 트롤이 반쯤 섞인 느낌, 2.5m): 굽은 등, 긴 팔, 큰 코와 긴 귀
		piece("Body", Vector3.new(2.4, 2.6, 1.6), CFrame.new(0, 0.4, 0.1) * CFrame.Angles(0.2, 0, 0), c)
		piece("Head", Vector3.new(1.4, 1.2, 1.4), CFrame.new(0, 1.95, -0.8), c)
		piece("Nose", Vector3.new(0.4, 0.55, 0.6), CFrame.new(0, 1.85, -1.6), dark)
		piece("EyeL", Vector3.new(0.18, 0.16, 0.1), CFrame.new(-0.35, 2.15, -1.5), Color3.fromRGB(240, 220, 80), neonEye)
		piece("EyeR", Vector3.new(0.18, 0.16, 0.1), CFrame.new(0.35, 2.15, -1.5), Color3.fromRGB(240, 220, 80), neonEye)
		for _, side in { -1, 1 } do
			piece("Ear", Vector3.new(0.2, 0.5, 1.1), CFrame.new(0.8 * side, 2.1, -0.6) * CFrame.Angles(0, 0.4 * side, -0.5 * side), c)
			piece("Tusk", Vector3.new(0.12, 0.35, 0.12), CFrame.new(0.3 * side, 1.5, -1.45), Color3.fromRGB(226, 216, 190))
			piece("Arm", Vector3.new(0.7, 2.8, 0.7), CFrame.new(1.6 * side, -0.4, -0.4), c)
			piece("Hand", Vector3.new(0.9, 0.6, 0.9), CFrame.new(1.6 * side, -1.95, -0.5), dark)
			piece("Leg", Vector3.new(0.8, 1.3, 0.9), CFrame.new(0.6 * side, -1.7, 0.2), dark)
		end
		piece("Loin", Vector3.new(2.0, 0.9, 1.7), CFrame.new(0, -0.9, 0.1), Color3.fromRGB(80, 66, 50), { Material = Enum.Material.Fabric })
	elseif def.look == "carnivaro" then
		-- 카니바로(원작: 인간형 언데드, 석궁, 밖으로 돌출된 송곳니는 체액으로 번들거린다): 두건 쓴 사냥꾼
		local wood = { Material = Enum.Material.Wood }
		local cloak = Color3.fromRGB(40, 36, 44)
		piece("Body", Vector3.new(1.7, 2.4, 1.1), CFrame.new(0, 0.3, 0), c)
		piece("Cloak", Vector3.new(1.9, 2.8, 0.2), CFrame.new(0, 0.1, 0.62), cloak, { Material = Enum.Material.Fabric })
		piece("Hood", Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, 1.95, 0.05), cloak, { Material = Enum.Material.Fabric })
		piece("Face", Vector3.new(0.9, 0.95, 0.3), CFrame.new(0, 1.85, -0.55), Color3.fromRGB(168, 160, 150))
		piece("FangL", Vector3.new(0.12, 0.5, 0.12), CFrame.new(-0.2, 1.4, -0.72), Color3.fromRGB(230, 230, 210), { Reflectance = 0.45 })
		piece("FangR", Vector3.new(0.12, 0.5, 0.12), CFrame.new(0.2, 1.4, -0.72), Color3.fromRGB(230, 230, 210), { Reflectance = 0.45 })
		piece("EyeL", Vector3.new(0.18, 0.14, 0.1), CFrame.new(-0.22, 2.0, -0.72), Color3.fromRGB(220, 60, 120), neonEye)
		piece("EyeR", Vector3.new(0.18, 0.14, 0.1), CFrame.new(0.22, 2.0, -0.72), Color3.fromRGB(220, 60, 120), neonEye)
		for _, side in { -1, 1 } do
			piece("Arm", Vector3.new(0.45, 1.9, 0.45), CFrame.new(1.05 * side, 0.1, -0.3) * CFrame.Angles(0.5, 0, 0), c)
			piece("Leg", Vector3.new(0.55, 1.6, 0.6), CFrame.new(0.45 * side, -1.7, 0), dark)
		end
		piece("Stock", Vector3.new(0.25, 0.25, 2.0), CFrame.new(0.4, 0.6, -1.3), Color3.fromRGB(70, 54, 40), wood)
		piece("Limb", Vector3.new(2.4, 0.18, 0.25), CFrame.new(0.4, 0.6, -2.2), Color3.fromRGB(50, 46, 44), { Material = Enum.Material.Metal })
		piece("Bolt", Vector3.new(0.1, 0.1, 1.4), CFrame.new(0.4, 0.72, -2.0), Color3.fromRGB(150, 150, 150), { Material = Enum.Material.Metal })
	elseif def.look == "hound" then
		-- 카니바로의 사냥개(설계): 갈비뼈가 드러난 마른 언데드 개
		piece("Body", Vector3.new(1.4, 1.2, 3.4), CFrame.new(0, 0.3, 0), c)
		for k = -1, 1 do
			piece("Rib", Vector3.new(1.45, 0.15, 0.22), CFrame.new(0, 0.2, -0.6 + k * 0.5), Color3.fromRGB(206, 198, 180))
		end
		piece("Head", Vector3.new(1.0, 0.9, 1.3), CFrame.new(0, 0.75, -2.1), c)
		piece("Snout", Vector3.new(0.6, 0.5, 0.9), CFrame.new(0, 0.55, -2.95), dark)
		piece("EyeL", Vector3.new(0.18, 0.18, 0.1), CFrame.new(-0.28, 0.9, -2.75), Color3.fromRGB(220, 60, 120), neonEye)
		piece("EyeR", Vector3.new(0.18, 0.18, 0.1), CFrame.new(0.28, 0.9, -2.75), Color3.fromRGB(220, 60, 120), neonEye)
		for _, side in { -1, 1 } do
			piece("LegF", Vector3.new(0.35, 1.8, 0.35), CFrame.new(0.5 * side, -1.2, -1.2), dark)
			piece("LegB", Vector3.new(0.35, 1.8, 0.35), CFrame.new(0.5 * side, -1.2, 1.2), dark)
		end
		piece("Tail", Vector3.new(0.25, 0.25, 1.6), CFrame.new(0, 0.6, 2.2) * CFrame.Angles(0.5, 0, 0), dark)
	elseif def.look == "dryad" then
		-- 드라이어드(설계): 나무껍질 몸에 잎사귀 머리, 분홍 꽃과 눈빛(「매혹」)
		local bark = { Material = Enum.Material.Wood }
		piece("Body", Vector3.new(1.4, 2.6, 1.0), CFrame.new(0, 0.2, 0), c, bark)
		piece("Roots", Vector3.new(2.4, 1.0, 2.2), CFrame.new(0, -1.5, 0), dark, { Shape = Enum.PartType.Ball, Material = Enum.Material.Wood })
		piece("Head", Vector3.new(1.0, 1.2, 1.0), CFrame.new(0, 1.95, 0), Color3.fromRGB(150, 120, 90), bark)
		piece("Hair", Vector3.new(2.0, 2.0, 1.6), CFrame.new(0, 2.35, 0.4), Color3.fromRGB(90, 140, 70), { Shape = Enum.PartType.Ball, Material = Enum.Material.Grass })
		piece("EyeL", Vector3.new(0.18, 0.14, 0.1), CFrame.new(-0.22, 2.0, -0.52), Color3.fromRGB(255, 170, 220), neonEye)
		piece("EyeR", Vector3.new(0.18, 0.14, 0.1), CFrame.new(0.22, 2.0, -0.52), Color3.fromRGB(255, 170, 220), neonEye)
		for k = 0, 3 do
			local a = k / 4 * math.pi * 2
			piece("Flower", Vector3.new(0.35, 0.35, 0.35), CFrame.new(math.cos(a) * 0.85, 2.9 + math.sin(a) * 0.3, 0.1 + math.sin(a) * 0.4), Color3.fromRGB(255, 150, 200), neonEye)
		end
		for _, side in { -1, 1 } do
			piece("Arm", Vector3.new(0.35, 2.2, 0.35), CFrame.new(1.0 * side, 0.4, -0.2) * CFrame.Angles(0.3, 0, 0.4 * side), dark, bark)
		end
	elseif def.look == "troll" then
		-- 트롤(원작): 4m가 넘는 체구, 입 밖으로 거대한 송곳니, 회백색 가죽, 꼽추처럼 굽은 척추, 기형적으로 벌어진 어깨
		piece("Body", Vector3.new(2.8, 2.6, 1.9), CFrame.new(0, 0.3, 0.15) * CFrame.Angles(0.35, 0, 0), c)
		piece("Hump", Vector3.new(2.4, 1.6, 1.6), CFrame.new(0, 1.5, 0.75) * CFrame.Angles(0.5, 0, 0), dark)
		for k = 0, 3 do -- 굽은 등뼈 마디
			piece("Spine", Vector3.new(0.35, 0.35, 0.5), CFrame.new(0, 2.0 - k * 0.45, 1.35 + k * 0.12), Color3.fromRGB(214, 206, 188))
		end
		piece("Head", Vector3.new(1.3, 1.1, 1.3), CFrame.new(0, 1.55, -1.25), c)
		piece("Brow", Vector3.new(1.4, 0.35, 0.5), CFrame.new(0, 1.9, -1.75), dark)
		piece("Jaw", Vector3.new(1.3, 0.55, 0.9), CFrame.new(0, 1.05, -1.6), dark)
		piece("EyeL", Vector3.new(0.18, 0.12, 0.1), CFrame.new(-0.32, 1.7, -1.92), Color3.fromRGB(255, 200, 60), neonEye)
		piece("EyeR", Vector3.new(0.18, 0.12, 0.1), CFrame.new(0.32, 1.7, -1.92), Color3.fromRGB(255, 200, 60), neonEye)
		for _, side in { -1, 1 } do
			piece("Tusk", Vector3.new(0.22, 0.9, 0.22), CFrame.new(0.45 * side, 1.45, -2.05) * CFrame.Angles(-0.3, 0, 0.15 * side), Color3.fromRGB(238, 230, 206))
			piece("Shoulder", Vector3.new(1.5, 1.3, 1.5), CFrame.new(1.85 * side, 1.15, -0.1), dark) -- 기형적으로 벌어진 어깨
			piece("Arm", Vector3.new(0.9, 3.0, 0.9), CFrame.new(2.0 * side, -0.6, -0.4), c)
			piece("Hand", Vector3.new(1.2, 0.8, 1.2), CFrame.new(2.0 * side, -2.3, -0.5), dark)
			piece("Leg", Vector3.new(1.0, 1.4, 1.1), CFrame.new(0.75 * side, -1.75, 0.3), dark)
		end
		piece("Loin", Vector3.new(2.4, 0.9, 2.0), CFrame.new(0, -0.95, 0.15), Color3.fromRGB(74, 62, 50), { Material = Enum.Material.Fabric })
	elseif def.look == "bluegiant" then
		-- 청갑 거신병(원작: 이족 보행 5m, 이름 그대로 푸른 갑주): 갑주를 두른 거인 병사, 큰 철퇴(설계)
		local metal = { Material = Enum.Material.Metal }
		local trim = Color3.fromRGB(176, 168, 140)
		piece("Body", Vector3.new(2.6, 2.6, 1.6), CFrame.new(0, 0.4, 0), c, metal)
		piece("Plate", Vector3.new(2.2, 1.8, 0.3), CFrame.new(0, 0.6, -0.85), c:Lerp(Color3.new(1, 1, 1), 0.12), metal)
		piece("Belt", Vector3.new(2.7, 0.45, 1.7), CFrame.new(0, -0.75, 0), trim, metal)
		piece("Tasset", Vector3.new(2.4, 1.0, 1.8), CFrame.new(0, -1.25, 0), dark, metal)
		piece("Helm", Vector3.new(1.2, 1.3, 1.2), CFrame.new(0, 2.25, 0), c, metal)
		piece("Crest", Vector3.new(0.25, 0.7, 1.3), CFrame.new(0, 3.05, 0.05), trim, metal)
		piece("Visor", Vector3.new(0.9, 0.14, 0.1), CFrame.new(0, 2.25, -0.62), Color3.fromRGB(140, 210, 255), neonEye)
		for _, side in { -1, 1 } do
			piece("Pauldron", Vector3.new(1.4, 0.8, 1.6), CFrame.new(1.6 * side, 1.55, 0), c, metal)
			piece("Arm", Vector3.new(0.75, 2.2, 0.75), CFrame.new(1.65 * side, 0.1, -0.1), dark, metal)
			piece("Gauntlet", Vector3.new(0.95, 0.8, 0.95), CFrame.new(1.65 * side, -1.2, -0.15), c, metal)
			piece("Leg", Vector3.new(0.9, 1.7, 1.0), CFrame.new(0.65 * side, -2.0, 0), dark, metal)
			piece("Greave", Vector3.new(1.0, 0.9, 1.1), CFrame.new(0.65 * side, -2.3, -0.08), c, metal)
		end
		piece("Haft", Vector3.new(0.3, 0.3, 4.2), CFrame.new(1.65, -1.2, -2.2), Color3.fromRGB(70, 60, 50), { Material = Enum.Material.Wood })
		piece("MaceHead", Vector3.new(1.4, 1.4, 1.4), CFrame.new(1.65, -1.2, -4.4), Color3.fromRGB(96, 98, 104), { Shape = Enum.PartType.Ball, Material = Enum.Material.Metal })
	elseif def.look == "goat" then
		-- 바이쿤두스(원작: 이족보행하는 산양, 늠름한 뿔, 초대형 핼버드) / 바포메트(상위 변이종: 검은 털, 불붙은 눈 — 설계)
		local horn = Color3.fromRGB(214, 200, 170)
		local metal = { Material = Enum.Material.Metal }
		local eyeC = if def.goatLord then Color3.fromRGB(255, 120, 40) else Color3.fromRGB(240, 210, 90)
		piece("Body", Vector3.new(1.9, 2.4, 1.3), CFrame.new(0, 0.4, 0), c, { Material = Enum.Material.Fabric })
		piece("Chest", Vector3.new(1.7, 1.2, 0.4), CFrame.new(0, 0.9, -0.62), c:Lerp(Color3.new(1, 1, 1), 0.15), { Material = Enum.Material.Fabric })
		piece("Head", Vector3.new(0.9, 1.1, 1.3), CFrame.new(0, 2.05, -0.35), c)
		piece("Snout", Vector3.new(0.6, 0.6, 0.7), CFrame.new(0, 1.75, -1.15), dark)
		piece("Beard", Vector3.new(0.35, 0.7, 0.25), CFrame.new(0, 1.25, -1.1), c:Lerp(Color3.new(1, 1, 1), 0.3), { Material = Enum.Material.Fabric })
		piece("EyeL", Vector3.new(0.16, 0.12, 0.1), CFrame.new(-0.3, 2.2, -0.95), eyeC, neonEye)
		piece("EyeR", Vector3.new(0.16, 0.12, 0.1), CFrame.new(0.3, 2.2, -0.95), eyeC, neonEye)
		for _, side in { -1, 1 } do
			piece("Horn", Vector3.new(0.3, 1.4, 0.3), CFrame.new(0.45 * side, 2.85, 0.05) * CFrame.Angles(-0.6, 0, -0.5 * side), horn)
			piece("HornTip", Vector3.new(0.22, 0.9, 0.22), CFrame.new(0.95 * side, 3.25, 0.6) * CFrame.Angles(-1.4, 0, -0.9 * side), horn)
			piece("Ear", Vector3.new(0.6, 0.2, 0.3), CFrame.new(0.65 * side, 2.2, -0.1), c)
			piece("Arm", Vector3.new(0.5, 1.9, 0.5), CFrame.new(1.2 * side, 0.2, -0.1), c)
			piece("Thigh", Vector3.new(0.6, 0.9, 0.7), CFrame.new(0.5 * side, -1.1, 0.1), c, { Material = Enum.Material.Fabric })
			piece("Shin", Vector3.new(0.35, 1.0, 0.35), CFrame.new(0.5 * side, -1.9, 0.35) * CFrame.Angles(-0.4, 0, 0), dark) -- 뒤로 꺾인 산양 다리
			piece("Hoof", Vector3.new(0.45, 0.3, 0.55), CFrame.new(0.5 * side, -2.4, 0.1), Color3.fromRGB(40, 34, 30))
		end
		piece("Shaft", Vector3.new(0.2, 6.2, 0.2), CFrame.new(1.3, 0.8, -0.5), Color3.fromRGB(70, 52, 36), { Material = Enum.Material.Wood })
		piece("Axe", Vector3.new(0.14, 1.6, 1.4), CFrame.new(1.3, 3.2, -1.1), Color3.fromRGB(150, 150, 146), metal)
		piece("Spike", Vector3.new(0.14, 1.2, 0.2), CFrame.new(1.3, 4.3, -0.5), Color3.fromRGB(150, 150, 146), metal)
	elseif def.look == "argos" then
		-- 미궁의 악마 아르고스(설계 외형): 몸 곳곳에 붉은 눈이 박힌 굽은 악마
		piece("Body", Vector3.new(2.2, 2.4, 1.5), CFrame.new(0, 0.4, 0.1) * CFrame.Angles(0.15, 0, 0), c)
		piece("Head", Vector3.new(1.4, 1.3, 1.3), CFrame.new(0, 2.05, -0.3), dark)
		piece("BigEye", Vector3.new(0.7, 0.7, 0.3), CFrame.new(0, 2.1, -0.95), Color3.fromRGB(255, 70, 60), neonEye)
		for k = 0, 7 do -- 몸에 박힌 눈
			local a = k / 8 * math.pi * 2
			piece("Eye", Vector3.new(0.22, 0.22, 0.15), CFrame.new(math.cos(a) * 0.8, 0.5 + math.sin(a) * 0.8, -0.78), Color3.fromRGB(255, 90, 70), neonEye)
		end
		for _, side in { -1, 1 } do
			piece("Horn", Vector3.new(0.25, 1.2, 0.25), CFrame.new(0.55 * side, 2.85, -0.2) * CFrame.Angles(0, 0, -0.4 * side), Color3.fromRGB(40, 30, 30))
			piece("Arm", Vector3.new(0.55, 2.4, 0.55), CFrame.new(1.4 * side, 0, -0.3) * CFrame.Angles(0.3, 0, 0), c)
			piece("Claw", Vector3.new(0.7, 0.5, 0.7), CFrame.new(1.4 * side, -1.3, -0.75), dark)
			piece("Leg", Vector3.new(0.7, 1.5, 0.8), CFrame.new(0.55 * side, -1.7, 0.1), dark)
			piece("Wing", Vector3.new(2.4, 1.6, 0.12), CFrame.new(1.4 * side, 1.6, 0.9) * CFrame.Angles(0, -0.5 * side, 0.3 * side), Color3.fromRGB(50, 30, 32))
		end
	elseif def.look == "minotaur" then
		-- 라르카즈(원작: 미노타우로스 상위 변이종, 피부를 덮은 거대한 불길 [불타는 가죽]): 소머리 거인, 큰 도끼(설계)
		local horn = Color3.fromRGB(230, 220, 196)
		piece("Body", Vector3.new(2.6, 2.6, 1.6), CFrame.new(0, 0.4, 0), c)
		piece("Chest", Vector3.new(2.2, 1.2, 0.3), CFrame.new(0, 1.0, -0.78), dark)
		piece("Head", Vector3.new(1.3, 1.3, 1.6), CFrame.new(0, 2.15, -0.4), c)
		piece("Muzzle", Vector3.new(0.9, 0.7, 0.6), CFrame.new(0, 1.85, -1.35), dark)
		piece("Ring", Vector3.new(0.5, 0.5, 0.1), CFrame.new(0, 1.65, -1.66), Color3.fromRGB(200, 170, 80), { Material = Enum.Material.Metal })
		piece("EyeL", Vector3.new(0.18, 0.12, 0.1), CFrame.new(-0.4, 2.35, -1.2), Color3.fromRGB(255, 140, 40), neonEye)
		piece("EyeR", Vector3.new(0.18, 0.12, 0.1), CFrame.new(0.4, 2.35, -1.2), Color3.fromRGB(255, 140, 40), neonEye)
		for _, side in { -1, 1 } do
			piece("Horn", Vector3.new(1.4, 0.32, 0.32), CFrame.new(0.95 * side, 2.7, -0.4) * CFrame.Angles(0, 0, 0.5 * side), horn)
			piece("HornTip", Vector3.new(0.25, 0.8, 0.25), CFrame.new(1.6 * side, 3.25, -0.4) * CFrame.Angles(0, 0, -0.2 * side), horn)
			piece("Arm", Vector3.new(0.8, 2.4, 0.8), CFrame.new(1.65 * side, 0.1, -0.1), c)
			piece("Leg", Vector3.new(0.9, 1.7, 1.0), CFrame.new(0.6 * side, -1.75, 0), dark)
			piece("Hoof", Vector3.new(0.9, 0.4, 1.0), CFrame.new(0.6 * side, -2.6, -0.05), Color3.fromRGB(30, 26, 24))
		end
		piece("Loin", Vector3.new(2.4, 1.0, 1.8), CFrame.new(0, -0.9, 0), Color3.fromRGB(60, 40, 30), { Material = Enum.Material.Fabric })
		piece("Haft", Vector3.new(0.3, 0.3, 4.6), CFrame.new(1.65, -0.9, -2.1), Color3.fromRGB(70, 50, 34), { Material = Enum.Material.Wood })
		piece("BladeU", Vector3.new(0.16, 2.0, 1.6), CFrame.new(1.65, -0.1, -4.1), Color3.fromRGB(120, 116, 110), { Material = Enum.Material.Metal })
		piece("BladeD", Vector3.new(0.16, 2.0, 1.6), CFrame.new(1.65, -1.7, -4.1), Color3.fromRGB(120, 116, 110), { Material = Enum.Material.Metal })
		for _, nm in { "Body", "Head" } do -- [불타는 가죽]
			local host = model:FindFirstChild(nm)
			if host then
				local fire = Instance.new("Fire")
				fire.Size = 6 * s
				fire.Heat = 9
				fire.Color = Color3.fromRGB(255, 110, 40)
				fire.SecondaryColor = Color3.fromRGB(255, 200, 90)
				fire.Parent = host
			end
		end
		local glow = Instance.new("PointLight")
		glow.Color = Color3.fromRGB(255, 130, 60)
		glow.Range = 22
		glow.Brightness = 1.6
		glow.Parent = model:FindFirstChild("Body")
	elseif def.look == "gardener" then
		-- 정원지기(설계): 뿌리가 다리가 된 나무 거인, 덩굴이 감긴 팔, 어깨에 꽃
		local bark = { Material = Enum.Material.Wood }
		local leaf = Color3.fromRGB(80, 120, 64)
		piece("Trunk", Vector3.new(2.6, 3.2, 1.8), CFrame.new(0, 0.6, 0), c, bark)
		piece("Crown", Vector3.new(3.6, 2.4, 3.0), CFrame.new(0, 2.9, 0.2), leaf, { Shape = Enum.PartType.Ball, Material = Enum.Material.Grass })
		piece("Face", Vector3.new(1.2, 1.0, 0.3), CFrame.new(0, 1.7, -0.92), c:Lerp(Color3.new(0, 0, 0), 0.4), bark)
		piece("EyeL", Vector3.new(0.18, 0.14, 0.1), CFrame.new(-0.3, 1.85, -1.08), Color3.fromRGB(170, 255, 140), neonEye)
		piece("EyeR", Vector3.new(0.18, 0.14, 0.1), CFrame.new(0.3, 1.85, -1.08), Color3.fromRGB(170, 255, 140), neonEye)
		for _, side in { -1, 1 } do
			piece("Arm", Vector3.new(0.8, 3.0, 0.8), CFrame.new(1.8 * side, 0.2, -0.2) * CFrame.Angles(0.2, 0, 0.15 * side), dark, bark)
			piece("Vine", Vector3.new(0.9, 0.25, 0.9), CFrame.new(1.8 * side, 0.6, -0.2), leaf, { Material = Enum.Material.Grass })
			piece("Root", Vector3.new(1.0, 1.6, 1.2), CFrame.new(0.7 * side, -1.8, 0) * CFrame.Angles(0, 0, 0.3 * side), dark, bark)
			piece("Bloom", Vector3.new(0.6, 0.6, 0.6), CFrame.new(1.3 * side, 2.2, -0.3), Color3.fromRGB(230, 120, 170), neonEye)
		end
	elseif def.look == "shade" then
		-- 기억의 그림자(설계): 얼굴 없는 검은 사람 꼴, 반쯤 비친다
		local smoky = { Transparency = 0.35, Material = Enum.Material.SmoothPlastic }
		piece("Body", Vector3.new(1.6, 2.4, 0.9), CFrame.new(0, 0.3, 0), c, smoky)
		piece("Head", Vector3.new(1.1, 1.2, 1.1), CFrame.new(0, 2.0, 0), c, { Shape = Enum.PartType.Ball, Transparency = 0.35 })
		piece("EyeL", Vector3.new(0.14, 0.14, 0.1), CFrame.new(-0.2, 2.05, -0.52), Color3.fromRGB(210, 210, 230), neonEye)
		piece("EyeR", Vector3.new(0.14, 0.14, 0.1), CFrame.new(0.2, 2.05, -0.52), Color3.fromRGB(210, 210, 230), neonEye)
		for _, side in { -1, 1 } do
			piece("Arm", Vector3.new(0.4, 2.2, 0.4), CFrame.new(1.0 * side, 0.1, -0.3) * CFrame.Angles(0.4, 0, 0), c, smoky)
			piece("Leg", Vector3.new(0.5, 1.6, 0.55), CFrame.new(0.4 * side, -1.7, 0), c, smoky)
		end
		piece("Trail", Vector3.new(1.4, 1.0, 1.4), CFrame.new(0, -2.3, 0.2), c, { Shape = Enum.PartType.Ball, Transparency = 0.6 })
	elseif def.look == "squirrel" then
		-- 밀라로든(원작): 등짝에 거울을 단 아이만 한 다람쥐. 큰 꼬리·둥근 눈(모습 세부는 설계)
		piece("Body", Vector3.new(1.6, 1.6, 2.0), CFrame.new(0, -0.2, 0.1), c, ball)
		piece("Head", Vector3.new(1.3, 1.2, 1.2), CFrame.new(0, 0.7, -1.0), c, ball)
		piece("Belly", Vector3.new(1.0, 1.1, 0.4), CFrame.new(0, -0.2, -0.8), Color3.fromRGB(236, 214, 180), ball)
		piece("EyeL", Vector3.new(0.3, 0.3, 0.1), CFrame.new(-0.32, 0.85, -1.6), Color3.fromRGB(20, 16, 14), ball)
		piece("EyeR", Vector3.new(0.3, 0.3, 0.1), CFrame.new(0.32, 0.85, -1.6), Color3.fromRGB(20, 16, 14), ball)
		piece("EarL", Vector3.new(0.3, 0.6, 0.2), CFrame.new(-0.45, 1.45, -0.9), dark)
		piece("EarR", Vector3.new(0.3, 0.6, 0.2), CFrame.new(0.45, 1.45, -0.9), dark)
		piece("Tail", Vector3.new(1.1, 2.4, 1.0), CFrame.new(0, 0.6, 1.5) * CFrame.Angles(-0.35, 0, 0), c, ball)
		piece("LegL", Vector3.new(0.4, 0.6, 0.5), CFrame.new(-0.45, -1.1, -0.2), dark)
		piece("LegR", Vector3.new(0.4, 0.6, 0.5), CFrame.new(0.45, -1.1, -0.2), dark)
		piece("MirrorFrame", Vector3.new(1.5, 1.7, 0.2), CFrame.new(0, 0.4, 0.95) * CFrame.Angles(-0.25, 0, 0), Color3.fromRGB(150, 120, 60), { Material = Enum.Material.Metal })
		piece("Mirror", Vector3.new(1.2, 1.4, 0.1), CFrame.new(0, 0.42, 1.07) * CFrame.Angles(-0.25, 0, 0), Color3.fromRGB(255, 150, 110), { Material = Enum.Material.Glass, Reflectance = 0.6 })
	elseif def.look == "ifrit" then
		-- 이프리트(원작: 온몸이 활활 타오르는 불로 덮인 짐승). 네 발 짐승 꼴, 등과 갈기는 불길(세부는 설계)
		local ember = { Material = Enum.Material.Neon }
		piece("Body", Vector3.new(2.6, 2.2, 5.0), CFrame.new(0, 0.4, 0), c)
		piece("Mane", Vector3.new(2.8, 2.4, 1.8), CFrame.new(0, 1.0, -1.8), Color3.fromRGB(255, 120, 40), ember)
		piece("Head", Vector3.new(1.6, 1.5, 1.9), CFrame.new(0, 1.1, -3.1), c)
		piece("Jaw", Vector3.new(1.2, 0.5, 1.2), CFrame.new(0, 0.45, -3.7), dark)
		piece("EyeL", Vector3.new(0.3, 0.2, 0.1), CFrame.new(-0.45, 1.35, -4.05), Color3.fromRGB(255, 240, 160), neonEye)
		piece("EyeR", Vector3.new(0.3, 0.2, 0.1), CFrame.new(0.45, 1.35, -4.05), Color3.fromRGB(255, 240, 160), neonEye)
		for _, side in { -1, 1 } do
			piece("Horn", Vector3.new(0.3, 1.2, 0.3), CFrame.new(0.55 * side, 2.1, -2.9) * CFrame.Angles(-0.4, 0, -0.3 * side), Color3.fromRGB(40, 30, 28))
			piece("LegF", Vector3.new(0.8, 2.2, 0.8), CFrame.new(1.0 * side, -1.3, -1.6), dark)
			piece("LegB", Vector3.new(0.8, 2.2, 0.8), CFrame.new(1.0 * side, -1.3, 1.6), dark)
			piece("Claw", Vector3.new(0.9, 0.3, 1.1), CFrame.new(1.0 * side, -2.35, -1.8), Color3.fromRGB(255, 140, 60), ember)
		end
		piece("Spine", Vector3.new(0.6, 0.8, 4.0), CFrame.new(0, 1.7, 0.3), Color3.fromRGB(255, 100, 30), ember)
		piece("Tail", Vector3.new(0.6, 0.6, 2.6), CFrame.new(0, 1.0, 3.4) * CFrame.Angles(0.5, 0, 0), Color3.fromRGB(255, 110, 40), ember)
	elseif def.kind == "dummy" and game:GetService("ServerStorage"):FindFirstChild("MonsterMeshes") and game:GetService("ServerStorage").MonsterMeshes:FindFirstChild("TrainingDummy") then
		-- 12-18 밤: 트리포 3D 허수아비(사용자 시안 5 「가죽 흉갑 과녁 + 받침」) — 밑면이 땅(뿌리 아래 3칸)에 닿게, 앞(과녁)이 −Z
		local mp = game:GetService("ServerStorage").MonsterMeshes.TrainingDummy:Clone()
		mp.Name = "Body"
		mp.Size = mp.Size * s
		mp.Anchored = false
		mp.CanCollide = false
		mp.CanQuery = false
		mp.CanTouch = false
		mp.Massless = true
		mp.CFrame = cf * CFrame.new(0, -3 * s + mp.Size.Y / 2, 0)
		mp.Parent = model
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = mp
		w.Parent = mp
		table.insert(visual, mp)
	elseif def.kind == "dummy" then
		-- 훈련장 허수아비(예비): 나무 기둥 + 짚 몸통 + 가로 막대 팔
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

	-- 몸에 붙은 불길(5층 불 계열, 설계): def.flame = 불 크기(배율). 불 효과는 몸통 하나에만(성능)
	if def.flame then
		local host = model:FindFirstChild("Body") or model:FindFirstChild("Trunk")
		if host then
			local fire = Instance.new("Fire")
			fire.Size = 4 * s * def.flame
			fire.Heat = 7
			fire.Color = Color3.fromRGB(255, 110, 40)
			fire.SecondaryColor = Color3.fromRGB(255, 200, 90)
			fire.Parent = host
			if def.flame >= 1.4 then
				local l = Instance.new("PointLight")
				l.Color = Color3.fromRGB(255, 130, 60)
				l.Range = 18
				l.Brightness = 1.4
				l.Shadows = false
				l.Parent = host
			end
		end
	end

	-- 발이 땅에 닿게 HipHeight 계산
	local lowest = 0
	for _, p in visual do
		local rel = root.CFrame:PointToObjectSpace(p.Position)
		local bottom = rel.Y - p.Size.Y / 2
		if p:IsA("Part") and p.Shape == Enum.PartType.Ball then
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
	local def = if elite then Monsters.elite(id) else Monsters.buffed(id) -- 일반 몬스터: 체력·공격·보상 강화(12-10)
	if def.raid then
		def = table.clone(def) -- 레이드(3등급): 인원수만큼 체력이 늘어나므로 몬스터마다 따로
	end
	local gy = groundY(pos)
	local model, hum, root, fill, bar, visual, hip = buildModel(def, CFrame.new(pos.X, gy + 10, pos.Z))
	local y = gy + root.Size.Y / 2 + hip + 0.05
	model:PivotTo(CFrame.new(pos.X, y, pos.Z) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
	model:SetAttribute("MonsterId", id)
	model:SetAttribute("DisplayName", def.name)
	-- 12-23 몬스터 레벨(Config/MonsterLevels): 층 순서 · 정예 +1. 하드는 HardService 가 +49
	local lv = MonsterLevels.of(id, group and group.floor)
	if lv and elite then
		lv += MonsterLevels.ELITE_ADD
	end
	model:SetAttribute("Lv", lv)
	model:SetAttribute("MaxHp", def.hp)
	model:SetAttribute("Hp", def.hp)
	if elite then
		model:SetAttribute("Elite", true) -- 클라이언트가 화면 위 큰 체력바를 띄운다
	end
	if def.boss then
		model:SetAttribute("Boss", true) -- 필드 보스(5층 이프리트·소울이터): 화면 위 큰 체력바
	end
	if def.raid then
		model:SetAttribute("Raid", true) -- 3등급 레이드(7층): 큰 체력바에 「레이드」
	end
	if def.rank == "guardian" then
		model:SetAttribute("Guardian", true) -- 균열 수호자(8층~): 큰 체력바에 「균열 수호자」
	end
	model.Parent = folder
	root:SetNetworkOwner(nil)

	local rec = {
		id = id, lv = lv, def = def, model = model, hum = hum, root = root, fill = fill, bar = bar, visual = visual,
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
	for _, fn in MonsterService.spawnHooks do
		fn(rec)
	end
	return rec
end

-- 무리 하나를 만든다. positions = 위치 목록. onWiped = 전멸했을 때 불릴 함수
function MonsterService.spawnGroup(id: string, positions: { Vector3 }, onWiped: (() -> ())?)
	local group = { id = id, members = {}, alive = 0, onWiped = onWiped, floor = nil :: number? }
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
	local group = { id = entries[1] and entries[1].id, members = {}, alive = 0, onWiped = onWiped, noNav = opts.noNav, nav = opts.nav, bold = opts.bold, floor = opts.floor }
	local chance = Workspace:GetAttribute("EliteChance") or opts.eliteChance or Monsters.ELITE.groupChance -- eliteChance: 탑 단계가 오를수록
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
	Remotes.CombatEvent:FireAllClients({ t = "crumble", pos = rec.root.Position, s = rec.def.scale }) -- 조각·빛가루(Vfx.crumble)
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
	-- 12-11 선점: 먼저 때린 파티(무리면 무리 전체를)가 차지 → 그 파티에서 관여한 사람만 보상. 나머지 서비스(마석·장비·업적)도 이 목록으로
	local claim = (rec.group and rec.group.claim) or rec.claim
	local rewardees, top = PartyService.rewardees(rec.damagers, claim and claim.key)
	for player in rewardees do
		-- 처치 보상은 경험치만(12-02 확정). 돈은 마석·전리품을 들고 나와 상점에 팔아서 번다
		-- 12-23 레벨 차이(메이플 방식): 나보다 많이 낮은 몬스터는 경험치를 아주 조금만
		local e = exp
		if rec.lv then
			e = math.max(1, math.floor(exp * MonsterLevels.expMult(player:GetAttribute("Level") or 1, rec.lv) + 0.5))
		end
		PlayerData.addExp(player, e)
		Remotes.CombatEvent:FireClient(player, { t = "reward", exp = e })
		QuestService.progress(player, "kill")
	end
	for _, fn in MonsterService.killListeners do
		task.spawn(fn, rec, rewardees, top)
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
	if rec.isPlayer then -- 12-11 PvP: 탐험가 대리 → PvPService(그 사람의 방어·회피로)
		return if MonsterService.pvpDamage then MonsterService.pvpDamage(rec, amount, attacker, crit) else nil
	end
	if rec.dead or rec.submerged then -- 모래 속 샌드웜은 맞지 않는다
		return nil
	end
	local def0 = rec.def
	rec.dormant = nil -- 맞으면 깬다
	if def0.dodge and attacker and not dotTick and math.random() < def0.dodge then
		-- 프로그맨 「미끈한 점액」(원작): 몸에 닿아도 미끄러져 빗나간다
		Remotes.CombatEvent:FireAllClients({ t = "miss", pos = rec.root.Position + Vector3.new(0, 3 * def0.scale, 0) })
		if not rec.target then
			alertGroup(rec, attacker)
		end
		return nil
	end
	if def0.heroPath and rec.hp < def0.hp * 0.5 then -- 오크 히어로 「영웅의 길」(원작): 체력 50% 아래면 모든 저항·방어 상승
		amount *= 1 - def0.heroPath
	end
	if rec.immune then -- 9층 드라이즌 [꿈꾸는 연못](원작): 범위 안에서 모든 피해 무효
		Remotes.CombatEvent:FireAllClients({ t = "miss", pos = rec.root.Position + Vector3.new(0, 3 * def0.scale, 0) })
		return nil
	end
	if rec.takenMult then -- 8층 균열: 천공 마법진(받는 피해 감소)·[빛의 가호] 등 수호자 패턴이 건다
		amount *= rec.takenMult
	end
	if rec.lv and attacker then -- 12-23 레벨 차이(메이플 방식): 내 레벨이 낮으면 덜 들어간다
		amount *= MonsterLevels.damageMult(attacker:GetAttribute("Level") or 1, rec.lv)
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
		-- 선점(12-11): 아무도 차지 안 했거나 30초 넘게 그 파티가 안 때렸으면 이 사람 파티가 차지. 무리는 무리째로
		local holder = rec.group or rec
		local c = holder.claim
		local key = PartyService.key(attacker)
		local t = os.clock()
		if not c or (c.key ~= key and t - c.t > PartyService.CLAIM_TIME) then
			holder.claim = { key = key, t = t }
		elseif c.key == key then
			c.t = t
		end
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
	if rec.hp <= 0 and rec.onLethal and rec.onLethal(rec) then
		return amount -- 쓰러지는 대신 다른 일이 일어난다(이블루스 [이교 제단] 부활 등)
	elseif rec.hp <= 0 then
		killMonster(rec)
	elseif def0.giant and not rec.giantDone and rec.hp < def0.hp * 0.5 then
		-- 오크 히어로 「거대화」(원작): 체력이 반 아래로 처음 떨어지면 몸이 커지고 힘이 세진다(배율은 설계)
		rec.giantDone = true
		local g = def0.giant
		local d = table.clone(def0)
		d.atk *= g
		d.scale *= g
		d.radius *= g
		d.attackRange *= g
		rec.def = d
		pcall(function()
			rec.model:ScaleTo(rec.model:GetScale() * g)
		end)
		Remotes.CombatEvent:FireAllClients({ t = "burst", pos = rec.root.Position, r = 7, color = Color3.fromRGB(255, 200, 120), dur = 0.7 })
	end
	return amount
end

-- 보상 없이 없앤다(사냥감이 층을 떠난 카니바로 등)
function MonsterService.remove(rec)
	if rec.dead then
		return
	end
	rec.dead = true
	MonsterService.active[rec.model] = nil
	rec.model:Destroy()
end

function MonsterService.knockback(rec, dir: Vector3, dist: number, duration: number)
	if rec.dead or rec.def.knockImmune then -- 아이안트로 「균형추」(원작): 넉백 면역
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
	if nav ~= nil and nav:isSafe(pos) then
		return true
	end
	for _, fn in MonsterService.safeChecks do
		if fn(pos) then
			return true
		end
	end
	return false
end

local function validTarget(player: Player?, rec: any?)
	if not player or not player.Parent then
		return nil, nil
	end
	local hum, root = playerParts(player)
	if not root then
		return nil, nil
	end
	if MonsterService.isHidden and MonsterService.isHidden(player) and not (rec and rec.def.seeStealth) then -- 리자드맨 척후병 「열 감지」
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
		return d <= (def.smell or 0) or (d <= def.aggro and hasLOS(eye(rec), root.Position))
	end
	return d <= def.aggro and hasLOS(eye(rec), root.Position)
end

local function pickTarget(rec, now: number): Player?
	if rec.prey then -- 카니바로(원작): 한 번 정한 사냥감은 끝까지 쫓는다
		if validTarget(rec.prey, rec) then
			return rec.prey
		end
	end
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
		local _, r = validTarget(rec.target, rec)
		-- 지역 길찾기(협곡 미로)가 있는 무리·영역형(데스핀드)은 집에서 잰다
		local from = if (type(rec.nav) == "table" and not rec.nav.always) or rec.def.homeLeash then rec.home else rec.root.Position -- always = 기둥만 피해 가는 길찾기(SteerNav)
		if r and flatDist(from, r.Position) <= rec.def.leash then
			return rec.target
		end
		rec.target = nil
	end
	if rec.def.preyRace then -- 하프 트롤(원작): 요정 무리를 스토킹한다 → 요정은 멀리서도 알아채고 먼저 노린다
		for _, p in Players:GetPlayers() do
			if p:GetAttribute("Race") == rec.def.preyRace then
				local _, r = validTarget(p, rec)
				if r and flatDist(rec.root.Position, r.Position) <= rec.def.aggro * 2.5 and math.abs(rec.root.Position.Y - r.Position.Y) < 16 then
					alertGroup(rec, p)
					return p
				end
			end
		end
	end
	for _, p in Players:GetPlayers() do
		local _, r = validTarget(p, rec)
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
	if nav and (nav.always or not (flatDist(pos, goal) < 30 and hasLOS(eye(rec), goal + Vector3.new(0, 1, 0)))) then
		local wp = nav:nextPoint(pos, goal, rec)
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

-- 12-18 몬스터 공격 예고(STATUS 「상태 이상·몬스터 예고」): 바닥 범위(부채꼴·원·직선) + 오래 모으는 공격은 몸에 기 모임(charge)
--   클라이언트: cone · zone · lane(VfxFx) · charge(StatusFx). 몬스터 3D 전이라 모양과 상관없이 읽히게
local TELE_RED = Color3.fromRGB(255, 70, 55)
local function tele(e)
	Remotes.CombatEvent:FireAllClients(e)
end
local function charge(rec, hold: number, color: Color3)
	if hold >= 0.6 then
		tele({ t = "charge", model = rec.model, hold = hold, color = color, s = rec.def.scale or 1 })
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
	local o = { source = rec, element = rec.def.element } -- element: 5층 불·어둠 계열(설계) — 화염·어둠 내성이 깎는다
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
	if def.windup >= 0.35 then -- 12-18 앞쪽 부채꼴(짧은 공격은 옅게)
		local d = Vector3.new(tr.Position.X - rec.root.Position.X, 0, tr.Position.Z - rec.root.Position.Z)
		tele({ t = "cone", pos = rec.root.Position, dir = if d.Magnitude > 0.1 then d.Unit else rec.root.CFrame.LookVector, r = def.attackRange + def.radius + 1, deg = 90, color = TELE_RED, hold = def.windup, dur = 0.18, soft = def.windup < 0.6 })
	end
	charge(rec, def.windup, TELE_RED)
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
						MonsterService.damagePlayer(p, def.atk, pos, { source = rec, ranged = true, element = def.element })
					end
					if MonsterService.statusPlayer and (def.poison or def.slow or def.soulDrain) then
						MonsterService.statusPlayer(p, { poison = def.poison, slow = def.slow, drain = def.soulDrain }) -- drain: 세이렌 여왕 [소용돌이](원작) 영혼력을 빼앗는다
					end
					-- 저주 쓰는 몹(12-10): every 번째 투사체마다 저주(흔적 +1 · 잠깐 받는 피해 +)
					local cz = def.curse
					if cz and cz.every and MonsterService.onCurse then
						rec.curseShots = (rec.curseShots or 0) + 1
						if rec.curseShots % cz.every == 0 then
							MonsterService.onCurse(p, cz.id)
						end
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
	tele({ t = "zone", pos = rec.root.Position, r = def.attackRange, color = Color3.fromRGB(190, 210, 255), hold = def.windup, dur = 0.25 }) -- 12-18 둘레 원
	charge(rec, def.windup, Color3.fromRGB(190, 210, 255))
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
	do -- 12-18 내려찍을 앞쪽 원
		local c0 = rec.root.Position + rec.root.CFrame.LookVector * slam.reach * def.scale
		tele({ t = "zone", pos = c0, r = slam.radius, color = Color3.fromRGB(255, 120, 50), hold = slam.windup, dur = 0.25 })
	end
	charge(rec, slam.windup, Color3.fromRGB(255, 140, 40))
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
	if tr then -- 12-18 노리는 사람 발밑 원
		tele({ t = "zone", pos = tr.Position, r = 2.6, color = Color3.fromRGB(255, 150, 70), hold = sp.windup, dur = 0.2 })
	end
	charge(rec, sp.windup, Color3.fromRGB(255, 160, 70))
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
	do -- 12-18 돌진 줄
		local d = Vector3.new(tr.Position.X - rec.root.Position.X, 0, tr.Position.Z - rec.root.Position.Z)
		if d.Magnitude > 0.1 then
			local len = (def.lungeSpeed or 40) * (def.lungeTime or 0.3) + def.radius + 2
			tele({ t = "lane", a = rec.root.Position, b = rec.root.Position + d.Unit * len, w = def.radius * 2 + 1.5, color = TELE_RED, hold = def.windup, dur = 0.2 })
		end
	end
	charge(rec, def.windup, TELE_RED)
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
					dotTick = true
					MonsterService.damage(rec, st.dps * (st.stacks or 1) * 0.5, st.owner, false)
					dotTick = false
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

---------------------------------------------------------------- 3층 행동(소환·지뢰·매혹·맞으면 상태 이상)
-- 맞으면 상태 이상(웜스톤 「저체온증」 등): def.hitStatus 를 걸고 이름을 띄운다
local function hitStatusFn(rec): ((Player) -> ())?
	local def = rec.def
	local cz = def.curse -- 저주 쓰는 몹(12-10, 커스스톤): 맞으면 chance 로 저주
	if not def.hitStatus and not (cz and cz.chance) then
		return nil
	end
	return function(p: Player)
		if def.hitStatus and MonsterService.statusPlayer then
			MonsterService.statusPlayer(p, def.hitStatus)
		end
		if cz and cz.chance and MonsterService.onCurse and math.random() < cz.chance then
			MonsterService.onCurse(p, cz.id)
		elseif def.hitNote then
			Remotes.CombatEvent:FireClient(p, { t = "note", text = def.hitNote })
		end
	end
end

-- 소환(데스핀드 「망자의 부름」·카니바로 사냥개): 싸우는 동안 cd 마다 count 마리, 살아 있는 소환수는 max 까지
local function trySummon(rec, target: Player, now: number)
	local sm = rec.def.summon
	if not sm or now < (rec.nextSummon or 0) then
		return
	end
	rec.nextSummon = now + sm.cd
	rec.summons = rec.summons or {}
	local alive = 0
	for _, s in rec.summons do
		if not s.dead then
			alive += 1
		end
	end
	local pos = rec.root.Position
	for _ = 1, math.min(sm.count, sm.max - alive) do
		local a = math.random() * math.pi * 2
		local spot = pos + Vector3.new(math.cos(a), 0, math.sin(a)) * (4 + math.random() * 4)
		local g = spawnOne(sm.id, spot, rec.group, false)
		if g then
			g.target = target
			g.prey = rec.prey
			table.insert(rec.summons, g)
			Remotes.CombatEvent:FireAllClients({ t = "burst", pos = g.root.Position - Vector3.new(0, 2, 0), r = 2.4, color = Color3.fromRGB(80, 70, 60), dur = 0.5 })
		end
	end
end

-- 카니바로 투명 지뢰(원작): 사냥감이 지나갈 만한 자리에 몰래 깔고, 다가가면 터진다. 감지 종족에겐 희미하게 보인다(GoblinTrap 태그)
local function placeMine(rec, target: Player)
	local mn = rec.def.mines
	local _, tr = playerParts(target)
	if not mn or not tr then
		return
	end
	local a = math.random() * math.pi * 2
	local at = tr.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * (4 + math.random() * 5)
	local gy = groundY(at)
	local part = Instance.new("Part")
	part.Name = "CarnivaroMine"
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.3, 2.2, 2.2)
	part.CFrame = CFrame.new(at.X, gy + 0.1, at.Z) * CFrame.Angles(0, 0, math.pi / 2)
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(200, 60, 110)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = folder
	game:GetService("CollectionService"):AddTag(part, "GoblinTrap")
	table.insert(mines, { part = part, rec = rec, radius = mn.radius, dmg = rec.def.atk * mn.mult, untilT = os.clock() + mn.life })
end

local function tickMines(now: number)
	for i = #mines, 1, -1 do
		local m = mines[i]
		local boom = false
		if now < m.untilT and m.part.Parent then
			local p0 = m.part.Position
			for _, p in Players:GetPlayers() do
				local _, r = playerParts(p)
				if r and flatDist(r.Position, p0) <= 3.2 and math.abs(r.Position.Y - p0.Y) < 6 then
					boom = true
					break
				end
			end
		end
		if boom then
			local p0 = m.part.Position
			Remotes.CombatEvent:FireAllClients({ t = "burst", pos = p0 + Vector3.new(0, 1, 0), r = m.radius, color = Color3.fromRGB(220, 80, 130), dur = 0.5 })
			for _, p in Players:GetPlayers() do
				local _, r = playerParts(p)
				if r and flatDist(r.Position, p0) <= m.radius and math.abs(r.Position.Y - p0.Y) < 8 and not inSafe(r.Position) and MonsterService.damagePlayer then
					MonsterService.damagePlayer(p, m.dmg, p0, { source = if m.rec.dead then nil else m.rec, knock = 7, stagger = 0.4 })
				end
			end
		end
		if boom or now >= m.untilT or not m.part.Parent then
			m.part:Destroy()
			table.remove(mines, i)
		end
	end
end

-- 이프리트 불기둥(설계): 둘레 사냥감 발밑과 그 주변 몇 곳이 달아오른 뒤(예고) 불기둥이 솟는다
local PILLAR_FX = Color3.fromRGB(255, 110, 40)
local function startPillars(rec, now: number)
	local def = rec.def
	local pl = def.pillars
	rec.attacking = true
	rec.nextPillars = now + pl.cd
	rec.nextAttack = now + pl.windup * 0.5 + def.cooldown
	rec.hum:MoveTo(rec.root.Position)
	flash(rec, PILLAR_FX)
	local spots = {}
	local c = rec.root.Position
	for _, p in Players:GetPlayers() do
		local _, r = playerParts(p)
		if r and flatDist(r.Position, c) <= pl.range then
			table.insert(spots, Vector3.new(r.Position.X, groundY(r.Position), r.Position.Z))
		end
	end
	for _ = 1, pl.extra do
		local a = math.random() * math.pi * 2
		local at = c + Vector3.new(math.cos(a), 0, math.sin(a)) * (6 + math.random() * (pl.range * 0.6))
		table.insert(spots, Vector3.new(at.X, groundY(at), at.Z))
	end
	local fx = pl.color or PILLAR_FX
	for _, g in spots do
		Remotes.CombatEvent:FireAllClients({ t = "zone", pos = g + Vector3.new(0, 0.3, 0), r = pl.radius, color = fx, hold = pl.windup, dur = 0.2 })
	end
	task.delay(pl.windup * 0.5, function()
		if not rec.dead then
			rec.attacking = false -- 불기둥이 솟는 동안에도 움직인다
		end
	end)
	task.delay(pl.windup, function()
		if rec.dead then
			return
		end
		for _, g in spots do
			Remotes.CombatEvent:FireAllClients({ t = "burst", pos = g + Vector3.new(0, 3, 0), r = pl.radius, color = fx, dur = 0.6 })
		end
		for _, p in Players:GetPlayers() do
			local _, r = playerParts(p)
			if r and not inSafe(r.Position) then
				for _, g in spots do
					if flatDist(g, r.Position) <= pl.radius and math.abs(r.Position.Y - g.Y) < 12 then
						if MonsterService.damagePlayer then
							MonsterService.damagePlayer(p, def.atk * pl.mult, g, { source = rec, knock = 4, stagger = 0.3, element = pl.element or "fire", magic = true })
						end
						break
					end
				end
			end
		end
		-- 스톰거쉬 [용맥] 뒤 [소용돌이](원작 스톰거쉬 정수 스킬): 뚫린 자리에서 소용돌이 — 안에 들면 묶이고 영혼력을 빼앗긴다
		local vx = pl.vortex
		if vx then
			for _, g in spots do
				Remotes.CombatEvent:FireAllClients({ t = "zone", pos = g + Vector3.new(0, 0.3, 0), r = vx.radius, color = Color3.fromRGB(170, 230, 240), hold = vx.dur, dur = 0.2 })
			end
			task.spawn(function()
				local caught = {}
				local t0 = os.clock()
				while os.clock() - t0 < vx.dur and not rec.dead do
					for _, p in Players:GetPlayers() do
						local _, r = playerParts(p)
						if r and not inSafe(r.Position) then
							for _, g in spots do
								if flatDist(g, r.Position) <= vx.radius and math.abs(r.Position.Y - g.Y) < 14 then
									if MonsterService.statusPlayer then
										MonsterService.statusPlayer(p, { root = if caught[p] then nil else vx.root, drain = vx.drain })
									end
									if not caught[p] then
										caught[p] = true
										if not vx.drain then -- 영혼력을 빼앗으면 그쪽(CombatService)에서 알린다 — 겹쳐 뜨지 않게
											Remotes.CombatEvent:FireClient(p, { t = "note", text = "소용돌이" })
										end
									end
									break
								end
							end
						end
					end
					task.wait(0.5)
				end
			end)
		end
	end)
end

-- 스톰거쉬 [폭풍의 눈](원작 스톰거쉬 정수 스킬): 주변에 소용돌이가 치며 그 안의 것들을 몇 초 동안 빨아들인다
local STORM_FX = Color3.fromRGB(150, 210, 220)
local function startStormEye(rec, now: number)
	local def = rec.def
	local se = def.stormEye
	rec.attacking = true
	rec.nextStorm = now + se.cd
	rec.nextAttack = now + se.dur + def.cooldown
	rec.hum:MoveTo(rec.root.Position)
	flash(rec, STORM_FX)
	local c = rec.root.Position
	Remotes.CombatEvent:FireAllClients({ t = "zone", pos = Vector3.new(c.X, groundY(c) + 0.3, c.Z), r = se.radius, color = STORM_FX, hold = se.dur, dur = 0.3 })
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < se.dur and not rec.dead do
			local at = rec.root.Position
			for _, p in Players:GetPlayers() do
				local _, r = playerParts(p)
				if r and not inSafe(r.Position) and flatDist(r.Position, at) <= se.radius and math.abs(r.Position.Y - at.Y) < 16 then
					if MonsterService.damagePlayer then
						MonsterService.damagePlayer(p, def.atk * se.mult, at, { source = rec, pull = se.pull, element = "wind", magic = true, trap = true })
					end
				end
			end
			task.wait(0.5)
		end
		if not rec.dead then
			rec.attacking = false
		end
	end)
end

-- 드라이어드 「매혹」(원작): 잠깐 홀려 움직이지도 공격하지도 못하고 드라이어드 쪽으로 끌려간다
local CHARM_FX = Color3.fromRGB(255, 150, 210)
local function startCharm(rec, target: Player, now: number)
	local ch = rec.def.charm
	rec.attacking = true
	rec.nextCharm = now + ch.cd
	rec.nextAttack = now + ch.windup + 0.6
	rec.hum:MoveTo(rec.root.Position)
	local _, tr = playerParts(target)
	if tr then
		faceTowards(rec, tr.Position)
	end
	flash(rec, CHARM_FX)
	if tr then -- 12-18 홀릴 사람 발밑
		tele({ t = "zone", pos = tr.Position, r = 2.4, color = CHARM_FX, hold = ch.windup, dur = 0.2 })
	end
	charge(rec, ch.windup, CHARM_FX)
	task.delay(ch.windup, function()
		rec.attacking = false
		if rec.dead or rec.status.stun or rec.status.fear then
			return
		end
		local _, r = playerParts(target)
		if not r or flatDist(rec.root.Position, r.Position) > ch.range or inSafe(r.Position) or not MonsterService.statusPlayer then
			return
		end
		Remotes.CombatEvent:FireAllClients({ t = "beam", a = eye(rec), b = r.Position, w = 0.3, h = 0.3, color = CHARM_FX, hold = 0.3, dur = 0.4 })
		MonsterService.statusPlayer(target, { charm = ch.dur })
		for _ = 1, 3 do
			local _, r2 = playerParts(target)
			if not r2 or rec.dead then
				break
			end
			local toward = Vector3.new(rec.root.Position.X - r2.Position.X, 0, rec.root.Position.Z - r2.Position.Z)
			if toward.Magnitude > 5 then
				Remotes.CombatEvent:FireClient(target, { t = "dash", dir = toward.Unit, dist = math.min(4, toward.Magnitude - 4), dur = 0.35 })
			end
			task.wait(ch.dur / 3)
		end
	end)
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
	if def.wakeR and rec.dormant == nil and not rec.woke then -- 석상인 척 서 있다가 가까이 오면 깨어난다(3층 무명 조각상)
		rec.dormant = not anyPlayerNear(rec.root.Position, def.wakeR) or nil
		rec.woke = not rec.dormant
	end
	if rec.dormant then -- 잠든 몬스터(7층 판텔리온 유적지): 침입자를 감지하기 전까지 그 자리에 가만히
		if def.wakeR and anyPlayerNear(rec.root.Position, def.wakeR) then
			rec.dormant, rec.woke = nil, true
		end
		return
	end
	if def.static then -- 움직이지 않는 장치(8층 균열 천공 마법진·이교 제단): 상태 이상만 돌고 아무것도 안 한다
		tickStatus(rec, now)
		return
	end

	tickStatus(rec, now)
	if rec.dead then
		return
	end
	local raid = def.raid -- 3등급 레이드(12-03 확정): 근처 인원수만큼 체력이 늘어난다(줄지는 않는다)
	if raid and now >= (rec.nextRaid or 0) then
		rec.nextRaid = now + 2
		local n = 0
		for _, p in Players:GetPlayers() do
			local _, r = playerParts(p)
			if r and flatDist(r.Position, rec.root.Position) <= MonsterService.raidRadius then
				n += 1
			end
		end
		rec.raidN = rec.raidN or 1
		if n > rec.raidN then
			local f = n / rec.raidN
			rec.raidN = n
			def.hp = math.floor(def.hp * f)
			rec.hp *= f
			hum.MaxHealth = def.hp
			hum.Health = rec.hp
			rec.model:SetAttribute("MaxHp", def.hp)
			rec.model:SetAttribute("Hp", rec.hp)
			rec.model:SetAttribute("RaidN", n)
			for _, p in Players:GetPlayers() do
				local _, r = playerParts(p)
				if r and flatDist(r.Position, rec.root.Position) <= MonsterService.raidRadius then
					Remotes.CombatEvent:FireClient(p, { t = "note", text = string.format("레이드 %d명", n) })
				end
			end
		end
	end
	local aura = def.aura -- 라르카즈 「불타는 가죽」(원작): 피부를 덮은 불길이 곁에 있는 자를 태운다
	if aura and now >= (rec.nextAura or 0) then
		rec.nextAura = now + 1
		for _, p in Players:GetPlayers() do
			local _, r = playerParts(p)
			if r and flatDist(r.Position, rec.root.Position) <= aura.radius * def.scale and math.abs(r.Position.Y - rec.root.Position.Y) < 10 and MonsterService.damagePlayer then
				MonsterService.damagePlayer(p, def.atk * aura.mult, rec.root.Position, { trap = true, element = aura.element })
			end
		end
	end
	local song = def.song -- 세이렌 여왕 [바다의 노래](원작): 오오라형 — 듣고 있는 시간에 비례해 능력치가 떨어진다(여기선 둔화가 점점 깊어짐, 설계)
	if song and now >= (rec.nextSong or 0) then
		rec.nextSong = now + 1
		rec.songStacks = rec.songStacks or {}
		for _, p in Players:GetPlayers() do
			local _, r = playerParts(p)
			if r and flatDist(r.Position, rec.root.Position) <= song.radius and math.abs(r.Position.Y - rec.root.Position.Y) < 14 and not inSafe(r.Position) then
				local n = (rec.songStacks[p] or 0) + 1
				rec.songStacks[p] = n
				if MonsterService.statusPlayer then
					MonsterService.statusPlayer(p, { slow = { mult = math.max(song.floor, 1 - song.per * n), dur = 1.4 } })
				end
				if n == 1 then
					Remotes.CombatEvent:FireClient(p, { t = "note", text = "바다의 노래" })
				end
			else
				rec.songStacks[p] = nil
			end
		end
	end
	local bh = def.burstHeal -- 트롤(원작): 잘린 자리에서 뼈가 자라고 살이 차오른다 — 체력이 깎이면 크게 한 번 아문다
	if bh and not rec.dead and rec.hp < def.hp * bh.below and now >= (rec.nextBurstHeal or 0) then
		rec.nextBurstHeal = now + bh.cd
		rec.hp = math.min(def.hp, rec.hp + def.hp * bh.heal)
		rec.hum.Health = rec.hp
		rec.fill.Size = UDim2.fromScale(math.clamp(rec.hp / def.hp, 0, 1), 1)
		rec.model:SetAttribute("Hp", rec.hp)
		Remotes.CombatEvent:FireAllClients({ t = "burst", pos = rec.root.Position, r = 3 * def.scale, color = Color3.fromRGB(226, 214, 186), dur = 0.6 })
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
	if def.summon then
		trySummon(rec, target, now)
	end
	if def.mines and d <= def.shootRange and now >= (rec.nextMine or 0) then
		rec.nextMine = now + def.mines.cd
		placeMine(rec, target)
	end
	if def.charm and d <= def.charm.range and now >= (rec.nextCharm or 0) and now >= rec.nextAttack and hasLOS(eye(rec), tr.Position) then
		startCharm(rec, target, now)
		return
	end
	if def.pillars and d <= def.pillars.range and now >= (rec.nextPillars or 0) and now >= rec.nextAttack then
		startPillars(rec, now)
		return
	end
	if def.stormEye and d <= def.stormEye.radius and now >= (rec.nextStorm or 0) and now >= rec.nextAttack then
		startStormEye(rec, now)
		return
	end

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
		-- 데스핀드: 느리게 다가와 칼팔로 벤다. 싸우는 동안 「망자의 부름」으로 땅에서 구울을 불러낸다(소환은 위 공통 처리)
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
			startMelee(rec, target, now, hitStatusFn(rec))
		elseif d > def.attackRange * 0.85 then
			moveToward(rec, tr.Position)
		else
			hum:MoveTo(pos)
		end
	else -- ghoul, gnome, 3층 근접(melee): 근접
		if d <= def.attackRange and now >= rec.nextAttack then
			startMelee(rec, target, now, hitStatusFn(rec))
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
			if #mines > 0 then
				local ok, err = pcall(tickMines, now)
				if not ok then
					warn("[MonsterService] 지뢰 오류:", err)
				end
			end
		end
	end)
end

MonsterService.buildModel = buildModel -- 도감 그림용 모형(CodexService)

return MonsterService
