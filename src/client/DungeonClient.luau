-- 던전 안 화면: 1층에 들어가면 어둡게(수정 빛만), 손에 든 작은 불빛, 방위 나침반,
-- 감지 종족(수인·요정)은 고블린 덫과 숨은 노움이 내 화면에서만 보인다, 계층군주 소환 시 화면 흔들림.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local UITheme = require(ReplicatedStorage.Shared.Config.UITheme)
local Floor1 = require(ReplicatedStorage.Shared.Config.Floor1)
local Floor2 = require(ReplicatedStorage.Shared.Config.Floor2)
local Floor3 = require(ReplicatedStorage.Shared.Config.Floor3)
local Floor4 = require(ReplicatedStorage.Shared.Config.Floor4)
local Floor5 = require(ReplicatedStorage.Shared.Config.Floor5)
local Floor6 = require(ReplicatedStorage.Shared.Config.Floor6)
local Floor7 = require(ReplicatedStorage.Shared.Config.Floor7)
local Floor8 = require(ReplicatedStorage.Shared.Config.Floor8)
local Rifts = require(ReplicatedStorage.Shared.Config.Rifts)
local Floor9 = require(ReplicatedStorage.Shared.Config.Floor9)
local Floor10 = require(ReplicatedStorage.Shared.Config.Floor10)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ScreenFx = require(script.Parent.ScreenFx)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local Floor3Fx = require(script.Parent.Floor3Fx)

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
local zone: string? = nil -- "F1" 수정동굴 / "F2N" 고블린 숲 … / "F3" 순례자의 길(필드별 조명은 따로 바꾼다)
local handLight: PointLight? = nil
local zoneSky: Sky? = nil -- 2층 구역 하늘(12-25 구역마다 그림, Config/Floor2.SKY)
local skyKey: string? = nil
local cloudsOff: Clouds? = nil
local mood = 0 -- 2층 구역 안에서 얼마나 깊이 왔나(0~1) → 조명을 섞음
local savedWind: Vector3? = nil
local third: string? = nil -- 3층에서 지금 자리의 조명 이름(Floor3.lookAt)

local function setSky(key: string?)
	if key == skyKey then
		return
	end
	skyKey = key
	local look = key and (Floor2.SKY[key] or Floor3.SKY[key])
	if zoneSky then
		zoneSky:Destroy()
		zoneSky = nil
	end
	if look then
		local sky = Instance.new("Sky")
		sky.Name = "ZoneSky"
		sky.StarCount = 0
		sky.CelestialBodiesShown = false
		for k, v in look do
			(sky :: any)[k] = v
		end
		sky.Parent = Lighting
		zoneSky = sky
	end
end

local function rootNow(): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- 1층에 들어서면 2층 하늘 그림을 미리 받아 둔다(구역에 들어선 순간 하늘이 새까맣거나 비지 않게)
local skiesAsked = false
local function preloadSkies()
	if skiesAsked then
		return
	end
	skiesAsked = true
	task.delay(4, function()
		local list = {}
		for _, look in Floor2.SKY do
			for _, id in look do
				table.insert(list, id)
			end
		end
		pcall(ContentProvider.PreloadAsync, ContentProvider, list)
	end)
end

local function enterDungeon(z: string)
	inside = true
	zone = z
	if z == "F1" then
		preloadSkies()
	elseif string.sub(z, 1, 2) == "F2" then
		Floor3Fx.preload()
	end
	ScreenFx.setDungeon(true)
	-- 들어서자마자 카메라를 캐릭터가 보는 쪽(갈 방향) 뒤로 돌린다. 예전 카메라 방향이 남아 있으면
	-- 도착 지점의 돌아가는 포탈 구슬을 정면으로 비추거나 그 안에 들어가 화면이 하얗게 된다
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		if look.Magnitude > 0.1 then
			look = look.Unit
			ShoulderCamera.lookAlong(look, -22) -- 12-14: 카메라를 직접 움직이게 바뀌어 CFrame 대신 방향으로
		end
	end
	saved = {}
	local lighting = if z == "F1" then DUNGEON_LIGHTING
		elseif z == "F3" then Floor3Fx.lightAt(if root then root.Position else Floor3.ORIGIN)
		elseif z == "F4" then Floor4.LIGHTING.DEFAULT
		elseif z == "F5" then Floor5.LIGHTING.DEFAULT
		elseif z == "F6" then Floor6.LIGHTING
		elseif z == "F7" then Floor7.LIGHTING.DEFAULT
		elseif z == "F8" then Floor8.LIGHTING
		elseif z == "F9" then Floor9.LIGHTING[player:GetAttribute("Floor9Field") or "ANCIENT"] or Floor9.LIGHTING.ANCIENT
		elseif z == "F10" then Floor10.LIGHTING[player:GetAttribute("Floor10Field") or "ABYSS"] or Floor10.LIGHTING.ABYSS
		elseif z == "RIFT" then Rifts.LIGHTING[player:GetAttribute("RiftType") or "KALHEUM"] or Rifts.LIGHTING.KALHEUM
		else Floor2.LIGHTING[string.sub(z, 3)] or DUNGEON_LIGHTING
	for k, v in lighting do
		(saved :: any)[k] = (Lighting :: any)[k];
		(Lighting :: any)[k] = v
	end
	-- 하늘·대기·햇빛 효과는 동굴 안에서 끈다 (내 화면에서만)
	table.clear(savedChildren)
	for _, c in Lighting:GetChildren() do
		if z ~= "F6" and z ~= "F8" and (c:IsA("Sky") or c:IsA("Atmosphere") or c:IsA("SunRaysEffect")) then -- 6층 대해는 진짜 하늘과 태양(원작), 8층 여명의 땅은 새벽 하늘(설계)
			table.insert(savedChildren, c)
			c.Parent = nil
		end
		-- 12-10: 마을 전용 후보정(해 질 녘 색보정·심도 흐림)이 던전까지 따라와 던전을 더 어둡고 흐리게 만들던 것 → 던전에선 끈다
		if (c:IsA("ColorCorrectionEffect") and c.Name ~= "HardTint") or c:IsA("DepthOfFieldEffect") then -- HardTint: 하드 서버 붉은 빛(12-11)은 남긴다
			table.insert(savedChildren, c)
			c.Parent = nil
		end
	end
	-- 바람(원작: 짐승의 소굴은 들어서면 바람이 세다)
	local wind = if z == "F8" then Floor8.WIND elseif z == "F3" then Workspace.GlobalWind else Floor2.WIND[string.sub(z, 3)] -- 8층: 따스한 바람(원작) · 3층은 필드마다(아래에서 섞음)
	if wind then
		savedWind = Workspace.GlobalWind
		Workspace.GlobalWind = wind
	end
	-- 2층: 구역마다 하늘 그림(고블린 숲은 천장에 흩뿌려진 별빛 — 원작). 마을 구름은 하늘 그림을 가리니 끈다
	local f2 = if string.sub(z, 1, 2) == "F2" then string.sub(z, 3) else nil
	if f2 then
		local r = rootNow()
		mood = if r then Floor2.mood(f2, r.Position) else 0
		setSky(f2)
	elseif z == "F3" then
		Floor3Fx.enter()
	end
	if f2 or z == "F3" then
		local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds")
		if clouds and clouds.Enabled then
			clouds.Enabled = false
			cloudsOff = clouds
		end
	end
end

local function leaveDungeon()
	if zone == "F3" then
		Floor3Fx.leave()
		third = nil
	end
	inside = false
	zone = nil
	setSky(nil)
	if cloudsOff then
		cloudsOff.Enabled = true
		cloudsOff = nil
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
	if player:GetAttribute("AbyssEye") then -- 녹타르 정수 [심연의 눈](기획서): 은신 간파
		return true
	end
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

	-- 12-23 「머리가 전구처럼 번쩍」: 손불이 몸 한가운데 있어 바로 옆 머리·팔만 하얗게 탔다 → 머리 위 앞쪽으로 옮기고 닿는 거리를 늘림(바닥 밝기는 비슷)
	local function ensureHandLight()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and (not handLight or not handLight:IsDescendantOf(root)) then
			local at = Instance.new("Attachment")
			at.Name = "HandLightAt"
			at.Position = Vector3.new(0, 9, -6)
			at.Parent = root
			local l = Instance.new("PointLight")
			l.Name = "HandLight"
			l.Color = Color3.fromRGB(255, 214, 170)
			l.Range = 24 -- 12-10: 손불이 너무 약해 던전이 지나치게 어둡던 것(12 → 16, 0.7 → 1) · 12-23 자리를 옮기며 24 · 0.8
			l.Brightness = 0.8
			l.Shadows = false
			l.Parent = at
			handLight = l
		end
	end

	-- 망자의 땅: 밴시 울음이 배경음처럼 끊임없이 들린다(원작). 멀리서 들리는 것처럼 작게, 간격·높낮이를 바꿔 가며
	task.spawn(function()
		local wail = Instance.new("Sound")
		wail.Name = "BansheeWail"
		wail.SoundId = "rbxassetid://9114568392"
		wail.SoundGroup = game:GetService("SoundService"):FindFirstChild("Town") :: SoundGroup? -- 설정 「주변 소리」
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
				elseif Floor3.contains(root.Position) or Floor3.inGarden(root.Position) then
					nowZone = "F3"
				elseif Floor4.contains(root.Position) then
					nowZone = "F4"
				elseif Floor5.contains(root.Position) or Floor5.inMirror(root.Position) then
					nowZone = "F5"
				elseif Floor6.contains(root.Position) or Floor6.deepAt(root.Position) then
					nowZone = "F6"
				elseif Floor7.contains(root.Position) then
					nowZone = "F7"
				elseif Floor8.contains(root.Position) then
					nowZone = "F8"
				elseif Rifts.contains(root.Position) then
					nowZone = "RIFT"
				elseif Floor9.contains(root.Position) or Floor9.hiddenAt(root.Position) then
					nowZone = "F9"
				elseif Floor10.contains(root.Position) or Floor10.roomAt(root.Position) then
					nowZone = "F10"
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
				local f6 = player:GetAttribute("Floor6Island")
				handLight.Enabled = inside and zone ~= "F8" and (zone ~= "F6" or f6 == "RUINS" or f6 == "ATLANTE" or f6 == "CATACOMB" or f6 == "ARTA_BASE") -- 6층 바다 위·8층 여명의 땅은 낮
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
			local dir = if zone and string.sub(zone, 1, 2) == "F2" then string.sub(zone, 3) else nil
			local hand = if dir then (mood > 0.5 and Floor2.HAND_FAR[dir] or Floor2.HAND[dir]) elseif zone == "F3" and third then Floor3.LIGHTING[third].hand else nil
			if Lighting:GetAttribute("DevHold") then -- 시험 도구: 조명을 손으로 만지는 동안
				return
			end
			local want = if hand then hand[1] else 0.8
			if handLight and handLight.Brightness ~= want then
				handLight.Brightness = want
				handLight.Range = if hand then hand[2] else 24
				handLight.Color = if hand then hand[3] else Color3.fromRGB(255, 214, 170)
			end
			return
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local pos = root.Position
			local goal = Floor1.AMBIENT_LIT
			local fogEnd = 420 -- 12-24: 큰길 끝까지, 트인 방 너머까지 보이게(190 → 300 → 420). 안개가 가까우면 넓어도 좁아 보임
			local at = Floor1.zoneAt(pos)
			if at == "HALL" then
				goal, fogEnd = Floor1.AMBIENT_HOLLOW, 280
			elseif at == "DARK" then
				goal, fogEnd = Floor1.AMBIENT_DARK, 130
			end
			if handLight and handLight.Range ~= 24 then -- 2층에서 돌아오면 원래대로
				handLight.Range, handLight.Color = 24, Color3.fromRGB(255, 214, 170)
			end
			if handLight then -- 천장 빛 아래에서는 손불까지 겹치면 얼굴이 하얗게 탐 → 밝은 데서는 줄이고 어두운 데서만 환하게
				local want = if at == "LIT" then 0.35 else 0.8
				handLight.Brightness += (want - handLight.Brightness) * math.min(1, dt * 2)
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

	-- 2층 조명: 깊이 들어갈수록 LIGHTING_FAR 로 섞고, 바위사막 모래폭풍(원작: 데쓰웜이 솟을 때) 동안은 안개가 확 짧아지고 바람이 거세진다
	RunService.RenderStepped:Connect(function(dt)
		if not zone or string.sub(zone, 1, 2) ~= "F2" or Lighting:GetAttribute("DevHold") then
			return
		end
		local dir = string.sub(zone, 3)
		local base = Floor2.LIGHTING[dir]
		if not base then
			return
		end
		local storm = Workspace:GetAttribute("Sandstorm" .. dir) == true
		local k = math.min(1, dt * 1.5)
		local far = Floor2.LIGHTING_FAR[dir]
		local fogEnd, fogStart, fogColor = base.FogEnd, base.FogStart, base.FogColor
		if far then
			local root = rootNow()
			if root then
				mood += (Floor2.mood(dir, root.Position) - mood) * math.min(1, dt * 1.2)
			end
			for key, b in far do
				local a = base[key]
				local v: any = if typeof(b) == "Color3" then a:Lerp(b, mood) else a + (b - a) * mood
				if key == "FogEnd" then
					fogEnd = v
				elseif key == "FogStart" then
					fogStart = v
				elseif key == "FogColor" then
					fogColor = v
				else
					(Lighting :: any)[key] = v
				end
			end
		end
		local goalEnd = if storm then Floor2.SANDSTORM.fogEnd else fogEnd
		local goalColor = if storm then Floor2.SANDSTORM.fogColor else fogColor
		Lighting.FogEnd += (goalEnd - Lighting.FogEnd) * k
		if dir == "W" then -- 폭풍이 짙어진 뒤에 하늘도 모래로(맑은 밤하늘에 안개만 짙으면 바위가 오려 붙인 것처럼 보임)
			setSky(if storm and Lighting.FogEnd < 110 then "WS" elseif not storm and Lighting.FogEnd > 130 then "W" else skyKey)
		end
		Lighting.FogStart = math.min(fogStart, Lighting.FogEnd * 0.3)
		Lighting.FogColor = Lighting.FogColor:Lerp(goalColor, k)
		local wind = if storm then Floor2.SANDSTORM.wind else Floor2.WIND[dir]
		if wind then
			Workspace.GlobalWind = Workspace.GlobalWind:Lerp(wind, k)
		end
	end)

	-- 층에 들어설 때 서버가 알려 준 방향(갈 쪽)으로 카메라를 돌린다. 숄더 카메라는 캐릭터를 카메라 방향으로 돌리므로
	-- 예전 카메라 방향이 남아 있으면 도착 지점 포탈 구슬을 정면으로 비춰 화면이 하얗게 된다
	Remotes.RunEvent.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" or e.t ~= "face" or typeof(e.look) ~= "Vector3" then
			return
		end
		local look = Vector3.new(e.look.X, 0, e.look.Z)
		if look.Magnitude < 0.1 then
			return
		end
		look = look.Unit
		for _ = 1, 3 do -- 서버가 옮긴 자리가 도착한 뒤에도 한두 번 더 맞춘다
			task.wait(0.1)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				ShoulderCamera.lookAlong(look, -18)
				root.CFrame = CFrame.lookAt(root.Position, root.Position + look)
			end
		end
	end)

	-- 3층: 필드마다 조명 · 하늘 · 바람(모양은 client/Floor3Fx)
	local LERP_KEYS = { "Ambient", "OutdoorAmbient", "FogColor" }
	local stood: Vector3? = nil -- 마지막으로 서 있던 자리(쓰러져 몸이 없는 사이에도 눈과 물결이 멈추지 않게)
	RunService.RenderStepped:Connect(function(dt)
		if zone ~= "F3" then
			stood = nil
			ScreenFx.setEye(0)
			return
		end
		local root = rootNow()
		stood = if root then root.Position else stood
		if not stood then
			return
		end
		local key, look = Floor3Fx.step(dt, stood)
		third = key
		setSky(look)
		Workspace.GlobalWind = Workspace.GlobalWind:Lerp(Floor3.WIND[key] or Vector3.zero, math.min(1, dt))
		ScreenFx.setEye(player:GetAttribute("WitchEye") or 0) -- 마녀의 눈: 한자리에 오래 있을수록 가장자리가 보랏빛으로 차오른다
	end)

	local challengerAura: Part? = nil -- 6층 아틀란테 [도전자]
	-- 4층 천공의 탑: 석실은 횃불빛, 인내의 시련(더위·추위·슬픔)·지혜의 미로마다 조명이 바뀐다. 추위엔 눈, 더위엔 불티
	local towerFx: Part? = nil
	local function towerParticles(kind: string?)
		if not towerFx then
			local p = Instance.new("Part")
			p.Name = "TowerAir"
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Transparency = 1
			p.Size = Vector3.new(60, 1, 60)
			p.Parent = Workspace.CurrentCamera
			local snow = Instance.new("ParticleEmitter")
			snow.Name = "Snow"
			snow.Color = ColorSequence.new(Color3.fromRGB(230, 240, 255))
			snow.Size = NumberSequence.new(0.18)
			snow.Lifetime = NumberRange.new(4, 6)
			snow.Speed = NumberRange.new(3, 6)
			snow.EmissionDirection = Enum.NormalId.Bottom
			snow.SpreadAngle = Vector2.new(20, 20)
			snow.Rate = 0
			snow.LightEmission = 0.3
			snow.Parent = p
			local ember = Instance.new("ParticleEmitter")
			ember.Name = "Ember"
			ember.Color = ColorSequence.new(Color3.fromRGB(255, 150, 60), Color3.fromRGB(255, 80, 30))
			ember.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0) })
			ember.Lifetime = NumberRange.new(2, 3.5)
			ember.Speed = NumberRange.new(2, 5)
			ember.EmissionDirection = Enum.NormalId.Top
			ember.SpreadAngle = Vector2.new(30, 30)
			ember.Rate = 0
			ember.LightEmission = 1
			ember.Parent = p
			local ash = Instance.new("ParticleEmitter") -- 5층 잿빛산맥: 내려앉는 재
			ash.Name = "Ash"
			ash.Color = ColorSequence.new(Color3.fromRGB(120, 116, 112), Color3.fromRGB(70, 68, 66))
			ash.Size = NumberSequence.new(0.22)
			ash.Lifetime = NumberRange.new(4, 6)
			ash.Speed = NumberRange.new(2, 4)
			ash.EmissionDirection = Enum.NormalId.Bottom
			ash.SpreadAngle = Vector2.new(35, 35)
			ash.Rate = 0
			ash.Parent = p
			towerFx = p
		end
		local p = towerFx :: Part
		local snow = p:FindFirstChild("Snow") :: ParticleEmitter
		local ember = p:FindFirstChild("Ember") :: ParticleEmitter
		snow.Rate = if kind == "COLD" then 90 else 0
		ember.Rate = if kind == "HEAT" then 40 else 0
		local ash = p:FindFirstChild("Ash") :: ParticleEmitter
		ash.Rate = if kind == "ASH" then 70 else 0
	end
	RunService.RenderStepped:Connect(function(dt)
		if zone == "F6" then
			-- 6층 대해: 바다 위는 낮(진짜 하늘), 물에 잠긴 유적지·아틀란테는 깊은 바다빛. [도전자](원작)는 발밑에 붉은 오오라
			local where = player:GetAttribute("Floor6Island")
			local L = if where == "RUINS" or where == "ATLANTE" then Floor6.DEEP.LIGHTING
				elseif where == "DOOM" then Floor6.DOOM.LIGHTING -- 종말의 기억: 온 섬이 불탄다(원작)
				elseif where == "CATACOMB" or where == "ARTA_BASE" then Floor6.DOOM.CATA_LIGHTING
				else Floor6.LIGHTING
			local k = math.min(1, dt * 1.5)
			for _, key in LERP_KEYS do
				(Lighting :: any)[key] = ((Lighting :: any)[key] :: Color3):Lerp(L[key], k)
			end
			Lighting.FogStart += (L.FogStart - Lighting.FogStart) * k
			Lighting.FogEnd += (L.FogEnd - Lighting.FogEnd) * k
			Lighting.Brightness += (L.Brightness - Lighting.Brightness) * k
			Lighting.ClockTime += (L.ClockTime - Lighting.ClockTime) * k
			Lighting.ExposureCompensation += (L.ExposureCompensation - Lighting.ExposureCompensation) * k
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			towerParticles(if where == "DOOM" then "HEAT" else nil) -- 종말의 기억: 불씨가 날린다
			if root and towerFx then
				towerFx.CFrame = CFrame.new(root.Position + Vector3.new(0, 18, 0))
			end
			local on = player:GetAttribute("Challenger") == true
			if on and not challengerAura then
				local a = Instance.new("Part")
				a.Name = "ChallengerAura"
				a.Shape = Enum.PartType.Cylinder
				a.Size = Vector3.new(0.2, 7, 7)
				a.Material = Enum.Material.Neon
				a.Color = Color3.fromRGB(255, 50, 50)
				a.Transparency = 0.45
				a.Anchored = true
				a.CanCollide = false
				a.CanQuery = false
				a.CanTouch = false
				a.Parent = Workspace.CurrentCamera
				challengerAura = a
			end
			if challengerAura then
				challengerAura.Transparency = if on and root then 0.45 + math.sin(os.clock() * 6) * 0.15 else 1
				if root then
					challengerAura.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, 0, math.pi / 2)
				end
			end
			return
		end
		if challengerAura then
			challengerAura.Transparency = 1
		end
		if zone == "F9" then
			-- 9층 별무덤: 필드마다 조명(맹독 용암지는 재, 꿈결 폭포는 몽환빛)
			local f = player:GetAttribute("Floor9Field")
			local L = Floor9.LIGHTING[f or "ANCIENT"] or Floor9.LIGHTING.ANCIENT
			local k = math.min(1, dt * 1.2)
			for _, key in LERP_KEYS do
				(Lighting :: any)[key] = ((Lighting :: any)[key] :: Color3):Lerp(L[key], k)
			end
			Lighting.FogStart += (L.FogStart - Lighting.FogStart) * k
			Lighting.FogEnd += (L.FogEnd - Lighting.FogEnd) * k
			Lighting.Brightness += (L.Brightness - Lighting.Brightness) * k
			Lighting.ExposureCompensation += (L.ExposureCompensation - Lighting.ExposureCompensation) * k
			local kind = if f == "VENOM" then "ASH" elseif f == "H_FIRE" then "HEAT" else nil
			towerParticles(kind)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and towerFx then
				towerFx.CFrame = CFrame.new(root.Position + Vector3.new(0, 18, 0))
			end
			return
		end
		if zone == "F10" then
			-- 10층 심연: 필드마다 조명(둥지는 핏빛, 늪은 독빛, 문 너머는 조금 밝게)
			local L = Floor10.LIGHTING[player:GetAttribute("Floor10Field") or "ABYSS"] or Floor10.LIGHTING.ABYSS
			local k = math.min(1, dt * 1.2)
			for _, key in LERP_KEYS do
				(Lighting :: any)[key] = ((Lighting :: any)[key] :: Color3):Lerp(L[key], k)
			end
			Lighting.FogStart += (L.FogStart - Lighting.FogStart) * k
			Lighting.FogEnd += (L.FogEnd - Lighting.FogEnd) * k
			Lighting.Brightness += (L.Brightness - Lighting.Brightness) * k
			Lighting.ExposureCompensation += (L.ExposureCompensation - Lighting.ExposureCompensation) * k
			towerParticles(if player:GetAttribute("Floor10Field") == "SWAMP" then "ASH" else nil)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and towerFx then
				towerFx.CFrame = CFrame.new(root.Position + Vector3.new(0, 18, 0))
			end
			return
		end
		if zone == "RIFT" then
			-- 균열: 종류마다 조명(적룡의 심처는 불티, 서리군주의 궁전은 눈)
			local kind0 = player:GetAttribute("RiftType")
			local L = Rifts.LIGHTING[kind0 or "KALHEUM"] or Rifts.LIGHTING.KALHEUM
			local k = math.min(1, dt * 1.5)
			for _, key in LERP_KEYS do
				(Lighting :: any)[key] = ((Lighting :: any)[key] :: Color3):Lerp(L[key], k)
			end
			Lighting.FogStart += (L.FogStart - Lighting.FogStart) * k
			Lighting.FogEnd += (L.FogEnd - Lighting.FogEnd) * k
			Lighting.Brightness += (L.Brightness - Lighting.Brightness) * k
			Lighting.ClockTime += (L.ClockTime - Lighting.ClockTime) * k
			Lighting.ExposureCompensation += (L.ExposureCompensation - Lighting.ExposureCompensation) * k
			local kind = if kind0 == "REDDRAGON" or kind0 == "HELLCASTLE" then "HEAT" elseif kind0 == "FROSTLORD" then "COLD" elseif kind0 == "NECROPOLIS" then "ASH" else nil
			towerParticles(kind)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and towerFx then
				towerFx.CFrame = CFrame.new(root.Position + Vector3.new(0, if kind == "HEAT" then -2 else 18, 0))
			end
			return
		end
		if zone == "F7" then
			-- 7층: 필드마다 조명(원귀의 협곡 짙은 안개, 용의 심처는 빛조차 없다 — 원작), 아이스록 평야엔 눈
			local f = player:GetAttribute("Floor7Field")
			local L = Floor7.LIGHTING[f or "DEFAULT"] or Floor7.LIGHTING.DEFAULT
			local k = math.min(1, dt * 1.2)
			for _, key in LERP_KEYS do
				(Lighting :: any)[key] = ((Lighting :: any)[key] :: Color3):Lerp(L[key], k)
			end
			Lighting.FogStart += (L.FogStart - Lighting.FogStart) * k
			Lighting.FogEnd += (L.FogEnd - Lighting.FogEnd) * k
			Lighting.Brightness += (L.Brightness - Lighting.Brightness) * k
			Lighting.ExposureCompensation += (L.ExposureCompensation - Lighting.ExposureCompensation) * k
			local kind = if f == "PLAIN" or f == "EYE" then "COLD" elseif f == "GREY" or f == "IMMORTAL" then "ASH" else nil
			towerParticles(kind)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and towerFx then
				towerFx.CFrame = CFrame.new(root.Position + Vector3.new(0, 18, 0))
			end
			return
		end
		if zone == "F5" then
			-- 5층 대마경: 필드마다 조명(스타트 포인트는 정육점 같은 빨간 조명 — 원작), 지옥불·용암·불의 거울엔 불티, 서리엔 눈, 잿빛산맥엔 재
			local f = player:GetAttribute("Floor5Field")
			local L = Floor5.LIGHTING[f or "DEFAULT"] or Floor5.LIGHTING.DEFAULT
			local k = math.min(1, dt * 1.2)
			for _, key in LERP_KEYS do
				(Lighting :: any)[key] = ((Lighting :: any)[key] :: Color3):Lerp(L[key], k)
			end
			Lighting.FogStart += (L.FogStart - Lighting.FogStart) * k
			Lighting.FogEnd += (L.FogEnd - Lighting.FogEnd) * k
			Lighting.Brightness += (L.Brightness - Lighting.Brightness) * k
			Lighting.ExposureCompensation += (L.ExposureCompensation - Lighting.ExposureCompensation) * k
			local kind = if f == "HELLFIRE" or f == "LAVA" or f == "MIRROR" then "HEAT" elseif f == "FROST" then "COLD" elseif f == "ASH" then "ASH" else nil
			towerParticles(kind)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and towerFx then
				towerFx.CFrame = CFrame.new(root.Position + Vector3.new(0, if kind == "HEAT" then -2 else 18, 0))
			end
			return
		end
		if zone ~= "F4" then
			if towerFx then
				towerParticles(nil)
			end
			return
		end
		local kind = player:GetAttribute("Floor4Zone")
		local L = Floor4.LIGHTING[kind or "DEFAULT"] or Floor4.LIGHTING.DEFAULT
		local k = math.min(1, dt * 1.5)
		for _, key in LERP_KEYS do
			(Lighting :: any)[key] = ((Lighting :: any)[key] :: Color3):Lerp(L[key], k)
		end
		Lighting.FogStart += (L.FogStart - Lighting.FogStart) * k
		Lighting.FogEnd += (L.FogEnd - Lighting.FogEnd) * k
		Lighting.ExposureCompensation += (L.ExposureCompensation - Lighting.ExposureCompensation) * k
		towerParticles(kind)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and towerFx then
			local y = if kind == "COLD" then 18 else -2
			towerFx.CFrame = CFrame.new(root.Position + Vector3.new(0, y, 0))
		end
	end)

	-- 마녀의 숲 「환각」(원작): 안개 너머에 몬스터 그림자가 서 있다가, 다가가면 사라진다(내 화면에서만)
	local terrainOnly = RaycastParams.new()
	terrainOnly.FilterType = Enum.RaycastFilterType.Include
	terrainOnly.FilterDescendantsInstances = { Workspace.Terrain }
	local function fakeShadow(root: BasePart)
		local cam = Workspace.CurrentCamera
		local look = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
		if look.Magnitude < 0.1 then
			return
		end
		local a = math.atan2(look.Unit.Z, look.Unit.X) + (math.random() - 0.5) * 2.4
		local dist = 30 + math.random() * 22
		local at = root.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * dist
		local hit = Workspace:Raycast(at + Vector3.new(0, 40, 0), Vector3.new(0, -80, 0), terrainOnly)
		local ground = if hit then hit.Position else at - Vector3.new(0, 3, 0)
		local model = Instance.new("Model")
		model.Name = "Hallucination"
		local tall = 0.9 + math.random() * 0.7
		local cf = CFrame.lookAt(ground, Vector3.new(root.Position.X, ground.Y, root.Position.Z))
		local parts = {}
		local function p(size: Vector3, off: Vector3, ballShape: boolean?)
			local part = Instance.new("Part")
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Material = Enum.Material.SmoothPlastic
			part.Color = Color3.fromRGB(10, 6, 14)
			part.Transparency = 1
			part.Size = size * tall
			if ballShape then
				part.Shape = Enum.PartType.Ball
			end
			part.CFrame = cf * CFrame.new(off * tall)
			part.Parent = model
			table.insert(parts, part)
		end
		p(Vector3.new(2.4, 4, 1.4), Vector3.new(0, 4, 0))
		p(Vector3.new(1.6, 1.6, 1.6), Vector3.new(0, 7, 0), true)
		p(Vector3.new(0.8, 3.6, 0.8), Vector3.new(-1.7, 3.6, 0))
		p(Vector3.new(0.8, 3.6, 0.8), Vector3.new(1.7, 3.6, 0))
		p(Vector3.new(0.9, 2.2, 0.9), Vector3.new(-0.6, 1.1, 0))
		p(Vector3.new(0.9, 2.2, 0.9), Vector3.new(0.6, 1.1, 0))
		model.Parent = Workspace.CurrentCamera
		for _, part in parts do
			TweenService:Create(part, TweenInfo.new(0.8), { Transparency = 0.25 }):Play()
		end
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < 6 do
				task.wait(0.1)
				local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if not r or (Vector3.new(r.Position.X - ground.X, 0, r.Position.Z - ground.Z)).Magnitude < 18 then
					break
				end
			end
			for _, part in parts do
				TweenService:Create(part, TweenInfo.new(0.25), { Transparency = 1 }):Play()
			end
			task.wait(0.3)
			model:Destroy()
		end)
	end

	-- 마녀의 숲 「환청」(원작): 뒤에서 누가 따라오는 발소리가 들린다(내 화면에서만)
	local function fakeSteps(root: BasePart)
		local back = -Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		if back.Magnitude < 0.1 then
			back = Vector3.new(0, 0, 1)
		end
		local side = Vector3.new(-back.Unit.Z, 0, back.Unit.X) * (math.random() - 0.5) * 16
		local at = root.Position + back.Unit * (10 + math.random() * 8) + side
		local holder = Instance.new("Part")
		holder.Anchored = true
		holder.CanCollide = false
		holder.CanQuery = false
		holder.CanTouch = false
		holder.Transparency = 1
		holder.Size = Vector3.new(1, 1, 1)
		holder.CFrame = CFrame.new(at)
		holder.Parent = Workspace.CurrentCamera
		local s = Instance.new("Sound")
		s.SoundId = "rbxasset://sounds/action_footsteps_plastic.mp3"
		s.Volume = 0.7
		s.RollOffMaxDistance = 80
		s.Parent = holder
		task.spawn(function()
			for _ = 1, math.random(4, 7) do
				s.PlaybackSpeed = 0.8 + math.random() * 0.25
				s.TimePosition = 0
				s:Play()
				task.wait(0.34 + math.random() * 0.08)
			end
			task.wait(0.5)
			holder:Destroy()
		end)
	end

	task.spawn(function()
		local nextShadow, nextSteps = 0, 0
		while true do
			task.wait(0.5)
			local now = os.clock()
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if zone == "F3" and root and player:GetAttribute("Disoriented") and not player:GetAttribute("AbyssEye") then -- [심연의 눈]: 환각 간파
				if now >= nextShadow then
					nextShadow = now + 7 + math.random() * 8
					fakeShadow(root)
				end
				if now >= nextSteps then
					nextSteps = now + 9 + math.random() * 10
					fakeSteps(root)
				end
			else
				nextShadow = math.max(nextShadow, now + 3)
				nextSteps = math.max(nextSteps, now + 5)
			end
		end
	end)

	-- 화면 흔들림(계층군주 소환 등)은 ScreenFx 가 CombatEvent "shake" 로 처리한다
end

return DungeonClient
