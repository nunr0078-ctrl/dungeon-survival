-- 던전 안 화면: 1층에 들어가면 어둡게(수정 빛만), 손에 든 작은 불빛, 방위 나침반,
-- 감지 종족(수인·요정)은 고블린 덫과 숨은 노움이 내 화면에서만 보인다, 계층군주 소환 시 화면 흔들림.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local UITheme = require(ReplicatedStorage.Shared.Config.UITheme)
local Floor1 = require(ReplicatedStorage.Shared.Config.Floor1)
local Floor2 = require(ReplicatedStorage.Shared.Config.Floor2)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ScreenFx = require(script.Parent.ScreenFx)

local player = Players.LocalPlayer
local DungeonClient = {}

local DUNGEON_LIGHTING = {
	Ambient = Floor1.AMBIENT_LIT,
	OutdoorAmbient = Floor1.AMBIENT_LIT,
	Brightness = 0,
	ClockTime = 0,
	FogColor = Color3.fromRGB(6, 4, 10),
	FogStart = 40,
	FogEnd = 190,
	EnvironmentDiffuseScale = 0,
	EnvironmentSpecularScale = 0,
	ExposureCompensation = 0.2,
}

local saved: { [string]: any }? = nil
local savedChildren: { Instance } = {}
local inside = false
local zone: string? = nil -- "F1" 수정동굴 / "F2N" 고블린 숲 …
local handLight: PointLight? = nil
local starSky: Sky? = nil
local savedWind: Vector3? = nil

local function enterDungeon(z: string)
	inside = true
	zone = z
	ScreenFx.setDungeon(true)
	-- 들어서자마자 카메라를 캐릭터가 보는 쪽(갈 방향) 뒤로 돌린다. 예전 카메라 방향이 남아 있으면
	-- 도착 지점의 돌아가는 포탈 구슬을 정면으로 비추거나 그 안에 들어가 화면이 하얗게 된다
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		if look.Magnitude > 0.1 then
			look = look.Unit
			Workspace.CurrentCamera.CFrame = CFrame.lookAt(root.Position - look * 13 + Vector3.new(0, 6, 0), root.Position + Vector3.new(0, 1.5, 0))
		end
	end
	saved = {}
	local lighting = if z == "F1" then DUNGEON_LIGHTING else Floor2.LIGHTING[string.sub(z, 3)] or DUNGEON_LIGHTING
	for k, v in lighting do
		(saved :: any)[k] = (Lighting :: any)[k];
		(Lighting :: any)[k] = v
	end
	-- 하늘·대기·햇빛 효과는 동굴 안에서 끈다 (내 화면에서만)
	table.clear(savedChildren)
	for _, c in Lighting:GetChildren() do
		if c:IsA("Sky") or c:IsA("Atmosphere") or c:IsA("SunRaysEffect") then
			table.insert(savedChildren, c)
			c.Parent = nil
		end
	end
	-- 바람(원작: 짐승의 소굴은 들어서면 바람이 세다)
	local wind = Floor2.WIND[string.sub(z, 3)]
	if wind then
		savedWind = Workspace.GlobalWind
		Workspace.GlobalWind = wind
	end
	-- 2층 고블린 숲: 천장의 별빛(원작, 2층 중 밝은 편) → 달 없는 밤하늘 별. 다른 지역은 별 없음
	if z == "F2N" then
		if not starSky then
			local sky = Instance.new("Sky")
			sky.Name = "StarSky"
			sky.StarCount = 5000
			sky.CelestialBodiesShown = false
			starSky = sky
		end
		(starSky :: Sky).Parent = Lighting
	end
end

local function leaveDungeon()
	inside = false
	zone = nil
	if starSky then
		starSky.Parent = nil
	end
	if savedWind then
		Workspace.GlobalWind = savedWind
		savedWind = nil
	end
	ScreenFx.setDungeon(false)
	if saved then
		for k, v in saved do
			(Lighting :: any)[k] = v
		end
	end
	saved = nil
	for _, c in savedChildren do
		c.Parent = Lighting
	end
	table.clear(savedChildren)
end

local function canDetect(): boolean
	local race = Races.list[player:GetAttribute("Race") or ""]
	if race ~= nil and race.bonus.detect == 1 then
		return true
	end
	-- 도적 패시브 「도굴꾼의 감」: 덫·숨은 것 감지
	return string.find(player:GetAttribute("Skills") or "", "R_Grave:", 1, true) ~= nil
end

local DIR_LABEL = { "북", "북동", "동", "남동", "남", "남서", "서", "북서" }

function DungeonClient.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "DungeonHUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")

	-- 나침반: 원작 탐험가들은 나침반으로 2층 포탈 방향을 잡는다
	local compass = Instance.new("TextLabel")
	compass.AnchorPoint = Vector2.new(0.5, 0)
	compass.Position = UDim2.new(0.5, 0, 0, 14)
	compass.Size = UDim2.fromOffset(120, 26)
	compass.BackgroundColor3 = Color3.fromRGB(22, 20, 28)
	compass.BackgroundTransparency = 0.3
	compass.FontFace = UITheme.Bold
	compass.TextSize = 15
	compass.TextColor3 = Color3.fromRGB(220, 205, 255)
	compass.Visible = false
	compass.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = compass

	local function ensureHandLight()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and (not handLight or handLight.Parent ~= root) then
			local l = Instance.new("PointLight")
			l.Name = "HandLight"
			l.Color = Color3.fromRGB(255, 214, 170)
			l.Range = 12
			l.Brightness = 0.7
			l.Shadows = false
			l.Parent = root
			handLight = l
		end
	end

	-- 망자의 땅: 밴시 울음이 배경음처럼 끊임없이 들린다(원작). 멀리서 들리는 것처럼 작게, 간격·높낮이를 바꿔 가며
	task.spawn(function()
		local wail = Instance.new("Sound")
		wail.Name = "BansheeWail"
		wail.SoundId = "rbxassetid://9114568392"
		wail.Parent = Workspace.CurrentCamera
		while true do
			task.wait(5 + math.random() * 8)
			if zone == "F2S" then
				wail.Volume = 0.12 + math.random() * 0.18
				wail.PlaybackSpeed = 0.8 + math.random() * 0.3
				wail.TimePosition = 0
				wail:Play()
			end
		end
	end)

	-- 구역 판정·감지는 자주 할 필요 없다
	task.spawn(function()
		while true do
			task.wait(0.25)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local nowZone: string? = nil
			if root then
				if Floor1.contains(root.Position) then
					nowZone = "F1"
				else
					local r = Floor2.regionAt(root.Position)
					nowZone = if r then "F2" .. r else nil
				end
			end
			if nowZone ~= zone then
				if zone then
					leaveDungeon()
				end
				if nowZone then
					enterDungeon(nowZone)
				end
			end
			compass.Visible = false -- 나침반은 진행 표시 띠(RunClient)에 합침
			if inside then
				ensureHandLight()
			end
			if handLight then
				handLight.Enabled = inside
			end

			-- 감지 종족: 덫과 숨은 노움이 반쯤 보인다
			if inside and canDetect() then
				for _, trap in CollectionService:GetTagged("GoblinTrap") do
					if trap:IsA("BasePart") and trap.Transparency > 0.3 then
						trap.Transparency = 0.25
					end
				end
				local monsters = Workspace:FindFirstChild("Monsters")
				if monsters then
					for _, m in monsters:GetChildren() do
						if m:GetAttribute("Hidden") then
							for _, p in m:GetDescendants() do
								if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency > 0.6 then
									p.Transparency = 0.55
								end
							end
						end
					end
				end
			end
		end
	end)

	-- 구역에 따라 밝기를 부드럽게 바꾼다: 수정 구역(보라빛) / 기념비 공동(어둑) / 최외곽 암흑지대(깜깜)
	local currentAmbient = Floor1.AMBIENT_LIT
	RunService.RenderStepped:Connect(function(dt)
		if zone ~= "F1" then -- 고리별 밝기는 1층 수정동굴만
			return
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local pos = root.Position
			local o = Floor1.ORIGIN
			local goal = Floor1.AMBIENT_LIT
			local fogEnd = 190
			if Vector3.new(pos.X - o.X, 0, pos.Z - o.Z).Magnitude <= Floor1.HOLLOW_RADIUS then
				goal, fogEnd = Floor1.AMBIENT_HOLLOW, 120
			elseif Floor1.ringAt(pos) >= Floor1.RING_OUTER - 0.4 then
				goal, fogEnd = Floor1.AMBIENT_DARK, 70
			end
			currentAmbient = currentAmbient:Lerp(goal, math.min(1, dt * 2))
			Lighting.Ambient = currentAmbient
			Lighting.OutdoorAmbient = currentAmbient
			Lighting.FogEnd += (fogEnd - Lighting.FogEnd) * math.min(1, dt * 2)
		end
		local look = Workspace.CurrentCamera.CFrame.LookVector
		-- 북 = -Z
		local angle = math.deg(math.atan2(look.X, -look.Z)) % 360
		local idx = math.floor((angle + 22.5) / 45) % 8 + 1
		compass.Text = string.format("%s  %d°", DIR_LABEL[idx], math.floor(angle + 0.5))
	end)

	-- 바위사막 모래폭풍(원작: 데쓰웜이 솟을 때): 안개가 확 짧아지고 바람이 거세진다
	RunService.RenderStepped:Connect(function(dt)
		if not zone or string.sub(zone, 1, 2) ~= "F2" then
			return
		end
		local dir = string.sub(zone, 3)
		local base = Floor2.LIGHTING[dir]
		if not base then
			return
		end
		local storm = Workspace:GetAttribute("Sandstorm" .. dir) == true
		local k = math.min(1, dt * 1.5)
		local goalEnd = if storm then Floor2.SANDSTORM.fogEnd else base.FogEnd
		local goalColor = if storm then Floor2.SANDSTORM.fogColor else base.FogColor
		Lighting.FogEnd += (goalEnd - Lighting.FogEnd) * k
		Lighting.FogStart = math.min(base.FogStart, Lighting.FogEnd * 0.3)
		Lighting.FogColor = Lighting.FogColor:Lerp(goalColor, k)
		local wind = if storm then Floor2.SANDSTORM.wind else Floor2.WIND[dir]
		if wind then
			Workspace.GlobalWind = Workspace.GlobalWind:Lerp(wind, k)
		end
	end)

	-- 화면 흔들림(계층군주 소환 등)은 ScreenFx 가 CombatEvent "shake" 로 처리한다
end

return DungeonClient
