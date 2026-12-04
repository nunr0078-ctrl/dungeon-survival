-- 마을 조명: 해 질 녘 (12-05 사용자 선택)
-- 방향: 밝은 게임이 아님 → 낮게 깔린 노을빛 + 푸른 하늘 그늘, 가로등·화로가 사는 시간대.
-- Studio 명령 모음에서 실행. 이전 낮 값은 Lighting 속성 Day_* 에 보관됨.
local L = game:GetService("Lighting")
for _, k in { "ClockTime", "GeographicLatitude", "Brightness", "Ambient", "OutdoorAmbient", "ColorShift_Top", "EnvironmentSpecularScale", "ExposureCompensation", "ShadowSoftness" } do
	if L:GetAttribute("Day_" .. k) == nil then L:SetAttribute("Day_" .. k, L[k]) end
end

-- 해: 서쪽(−X) 지평선 바로 위(약 4°) — 「더 검은 하늘에 해가 지는 느낌」(12-05 v2)
L.ClockTime = 17.75
L.GeographicLatitude = 20
L.Brightness = 2.2
L.Ambient = Color3.fromRGB(58, 48, 56)
L.OutdoorAmbient = Color3.fromRGB(112, 90, 96)
L.ColorShift_Top = Color3.fromRGB(255, 168, 108)
L.ColorShift_Bottom = Color3.fromRGB(40, 30, 45)
L.EnvironmentSpecularScale = 1 -- 반사 강하게
L.EnvironmentDiffuseScale = 1
L.ShadowSoftness = 0.25
L.ExposureCompensation = -0.15 -- 어둑하게(광장 가운데가 너무 까매지지 않는 선)

-- 대기: 노을 쪽은 분홍·주황, 먼 곳은 보랏빛 회색으로 흐림 (안개 진하기는 city_backdrop.luau 값 유지)
local atm = L:FindFirstChildOfClass("Atmosphere")
atm.Color = Color3.fromRGB(196, 163, 148)
atm.Decay = Color3.fromRGB(104, 82, 94)
atm.Glare = 0.6

-- 후보정: 채도 살짝↓, 대비↑, 따뜻한 색조
local cc = L:FindFirstChild("DuskGrade") or Instance.new("ColorCorrectionEffect")
cc.Name = "DuskGrade"
cc.Brightness = -0.02
cc.Contrast = 0.16
cc.Saturation = 0.08 -- 「색감 좀 나오게」(12-05)
cc.TintColor = Color3.fromRGB(255, 232, 212)
cc.Parent = L

local bloom = L:FindFirstChildOfClass("BloomEffect")
bloom.Intensity = 0.6; bloom.Size = 28; bloom.Threshold = 1.4
local rays = L:FindFirstChildOfClass("SunRaysEffect")
rays.Intensity = 0.08; rays.Spread = 0.7
local dof = L:FindFirstChildOfClass("DepthOfFieldEffect")
dof.Enabled = true; dof.FarIntensity = 0.2; dof.FocusDistance = 40; dof.InFocusRadius = 120; dof.NearIntensity = 0

-- 가로등·화로·촛대(FX 폴더의 PointLight): 1.9배, 주황빛, 그림자 없음(성능)
for _, l in workspace:GetDescendants() do
	if l:IsA("PointLight") and l.Parent and l.Parent.Name == "FX" then
		if l:GetAttribute("DayBrightness") == nil then l:SetAttribute("DayBrightness", l.Brightness) end
		l.Brightness = l:GetAttribute("DayBrightness") * 1.9
		l.Color = Color3.fromRGB(255, 176, 104)
		l.Shadows = false
	end
end

-- 경계 안개 띠도 노을빛 회색
local fog = workspace:FindFirstChild("CityBackdrop") and workspace.CityBackdrop:FindFirstChild("EdgeFog")
if fog then
	for _, p in fog:GetChildren() do
		p:FindFirstChildOfClass("ParticleEmitter").Color = ColorSequence.new(Color3.fromRGB(196, 180, 178))
	end
end

-- 광택(12-05): 주요 건물·포탈은 매끈한 재질 + 반사 0.1~0.12, 길·광장 바닥은 원래 재질 유지 + 반사 0.08~0.1
-- (길에 SmoothPlastic 을 주면 하늘을 비춰 하얗게 번쩍여서 뺌). 원래 값은 DayReflectance·DayMaterial 속성
local function gloss(root, v, smooth)
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.5 then
			if p:GetAttribute("DayReflectance") == nil then p:SetAttribute("DayReflectance", p.Reflectance) end
			if smooth then
				if p:GetAttribute("DayMaterial") == nil then p:SetAttribute("DayMaterial", p.Material.Name) end
				p.Material = Enum.Material.SmoothPlastic
			end
			p.Reflectance = v
		end
	end
end
for _, m in workspace.Plaza:GetChildren() do
	if m.Name ~= "Props" and m.Name ~= "GrassFrame" and m.Name ~= "Ground" and m.Name ~= "PlazaFloor" then gloss(m, 0.1, true) end
end
if workspace.Plaza:FindFirstChild("PlazaFloor") then workspace.Plaza.PlazaFloor.Reflectance = 0.08 end
if workspace:FindFirstChild("TownRoads") then gloss(workspace.TownRoads, 0.1, false) end
if workspace:FindFirstChild("DS_Portal") then gloss(workspace.DS_Portal, 0.12, true) end

-- 가로등 은은하게 v3(12-05): 코드로 그린 빛 텍스처(블렌더 numpy → PNG → Open Cloud 업로드)
--   원본 문서\DungeonAssets\vfx_tex\ds_glow.png · ds_flare.png · ds_pool.png
local GLOW = "rbxassetid://138515634010311"  -- 부드러운 빛무리(데칼 77607895201826)
local FLARE = "rbxassetid://117668346286721" -- 빛무리 + 옅은 빛줄기(데칼 92763733533846)
local POOL = "rbxassetid://112149066470948"  -- 바닥 빛 웅덩이, 가장자리 불규칙(데칼 114375150850997)
local function halo(att, studs, tex, col, bright, tr)
	local old = att:FindFirstChild("Halo")
	if old then old:Destroy() end
	local bb = Instance.new("BillboardGui")
	bb.Name = "Halo"; bb.Size = UDim2.fromScale(studs, studs)
	bb.LightInfluence = 0; bb.Brightness = bright; bb.MaxDistance = 500; bb.AlwaysOnTop = false
	local im = Instance.new("ImageLabel")
	im.Size = UDim2.fromScale(1, 1); im.BackgroundTransparency = 1
	im.Image = tex; im.ImageColor3 = col; im.ImageTransparency = tr or 0; im.Parent = bb
	bb.Parent = att
end
local pools = workspace:FindFirstChild("LampPools") or Instance.new("Folder")
pools.Name = "LampPools"; pools:ClearAllChildren(); pools.Parent = workspace
local prp = RaycastParams.new()
prp.FilterType = Enum.RaycastFilterType.Exclude
prp.FilterDescendantsInstances = { workspace.Plaza.Props, pools }
local k = 0
for _, l in workspace:GetDescendants() do
	if l:IsA("PointLight") and l.Parent and l.Parent.Name == "FX" and l.Parent:IsA("Attachment") then
		local att = l.Parent
		local prop = att.Parent and att.Parent.Name
		if prop == "lamptall" then
			l.Brightness = 0.9; l.Range = 26; l.Color = Color3.fromRGB(255, 168, 92)
			local sp = att:FindFirstChild("Pool") or Instance.new("SpotLight")
			sp.Name = "Pool"; sp.Face = Enum.NormalId.Bottom; sp.Angle = 120; sp.Brightness = 1.6; sp.Range = 26
			sp.Color = Color3.fromRGB(255, 176, 100); sp.Shadows = false; sp.Parent = att
			-- 빛줄기(별 모양)는 「삐져나와 안 예쁨」(12-05) → 부드러운 빛무리만, 일렁임은 TownAmbience
			halo(att, 9, GLOW, Color3.fromRGB(255, 160, 78), 2.4, 0.2)
			-- 바닥에 비치는 빛 웅덩이(빛 영향 안 받는 SurfaceGui, 등마다 회전 달리)
			local p = att.WorldPosition
			local hit = workspace:Raycast(p, Vector3.new(0, -60, 0), prp)
			local gy = hit and hit.Position.Y or 0.5
			local pool = Instance.new("Part")
			pool.Name = "Pool"; pool.Anchored = true; pool.CanCollide = false; pool.CanQuery = false
			pool.CanTouch = false; pool.CastShadow = false; pool.Transparency = 1
			pool.Size = Vector3.new(28, 0.05, 28)
			pool.CFrame = CFrame.new(p.X, gy + 0.08, p.Z) * CFrame.Angles(0, math.rad(k * 37), 0)
			local sg = Instance.new("SurfaceGui")
			sg.Face = Enum.NormalId.Top; sg.LightInfluence = 0; sg.Brightness = 1.8
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 10
			local im = Instance.new("ImageLabel")
			im.Size = UDim2.fromScale(1, 1); im.BackgroundTransparency = 1; im.Image = POOL
			im.ImageColor3 = Color3.fromRGB(255, 150, 70); im.ImageTransparency = 0.3; im.Parent = sg
			sg.Parent = pool; pool.Parent = pools
			k += 1
		elseif prop == "brazier" then
			halo(att, 8, GLOW, Color3.fromRGB(255, 120, 40), 2.6, 0.15)
		end
	end
end
for _, l in workspace:GetDescendants() do
	if l:IsA("PointLight") and l.Parent and l.Parent.Name == "L" then
		if l:GetAttribute("DayBrightness") == nil then l:SetAttribute("DayBrightness", l.Brightness) end
		l.Brightness = 0.32; l.Color = Color3.fromRGB(255, 176, 112) -- 「건물 안 너무 밝음」(12-05) 톤다운
	end
end
local bl = L:FindFirstChildOfClass("BloomEffect")
bl.Threshold = 1.05; bl.Intensity = 0.85; bl.Size = 40 -- 화면 전체 은은한 빛 번짐
