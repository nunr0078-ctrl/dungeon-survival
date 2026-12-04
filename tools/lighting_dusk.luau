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
L.OutdoorAmbient = Color3.fromRGB(98, 78, 82)
L.ColorShift_Top = Color3.fromRGB(255, 168, 108)
L.ColorShift_Bottom = Color3.fromRGB(40, 30, 45)
L.EnvironmentSpecularScale = 1 -- 반사 강하게
L.EnvironmentDiffuseScale = 1
L.ShadowSoftness = 0.25
L.ExposureCompensation = -0.3 -- 전체 한 단계 어둑하게

-- 대기: 노을 쪽은 분홍·주황, 먼 곳은 보랏빛 회색으로 흐림 (안개 진하기는 city_backdrop.luau 값 유지)
local atm = L:FindFirstChildOfClass("Atmosphere")
atm.Color = Color3.fromRGB(196, 163, 148)
atm.Decay = Color3.fromRGB(104, 82, 94)
atm.Glare = 0.6

-- 후보정: 채도 살짝↓, 대비↑, 따뜻한 색조
local cc = L:FindFirstChild("DuskGrade") or Instance.new("ColorCorrectionEffect")
cc.Name = "DuskGrade"
cc.Brightness = -0.02
cc.Contrast = 0.12
cc.Saturation = -0.12
cc.TintColor = Color3.fromRGB(255, 238, 222)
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

-- 건물·길·포탈에 은은한 반사(원래 값은 DayReflectance 속성)
local function refl(root, v)
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.5 then
			if p:GetAttribute("DayReflectance") == nil then p:SetAttribute("DayReflectance", p.Reflectance) end
			p.Reflectance = v
		end
	end
end
for _, m in workspace.Plaza:GetChildren() do
	if m.Name ~= "Props" and m.Name ~= "GrassFrame" and m.Name ~= "Ground" then refl(m, 0.06) end
end
if workspace:FindFirstChild("TownRoads") then refl(workspace.TownRoads, 0.1) end
if workspace:FindFirstChild("DS_Portal") then refl(workspace.DS_Portal, 0.08) end

-- 가로등 은은하게(12-05 「삭막한 도시 같다」 피드백): 바닥에 빛 웅덩이 + 등 둘레 부드러운 후광 + 건물 안 따뜻한 등
local function halo(att, studs, col, a0, bright)
	local old = att:FindFirstChild("Halo")
	if old then old:Destroy() end
	local bb = Instance.new("BillboardGui")
	bb.Name = "Halo"; bb.Size = UDim2.fromScale(studs, studs)
	bb.LightInfluence = 0; bb.Brightness = bright; bb.MaxDistance = 400; bb.AlwaysOnTop = false
	local N = 9 -- 겹친 원 9장 → 가장자리 없는 부드러운 빛
	for i = 1, N do
		local s = 1 - (i - 1) / N * 0.85
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5); f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromScale(s, s); f.BackgroundColor3 = col; f.BackgroundTransparency = a0
		f.BorderSizePixel = 0; f.ZIndex = i
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0.5, 0); c.Parent = f
		f.Parent = bb
	end
	bb.Parent = att
end
for _, l in workspace:GetDescendants() do
	if l:IsA("PointLight") and l.Parent and l.Parent.Name == "FX" and l.Parent:IsA("Attachment") then
		local att = l.Parent
		local prop = att.Parent and att.Parent.Name
		if prop == "lamptall" then
			l.Brightness = 0.9; l.Range = 26; l.Color = Color3.fromRGB(255, 168, 92)
			local sp = att:FindFirstChild("Pool") or Instance.new("SpotLight")
			sp.Name = "Pool"; sp.Face = Enum.NormalId.Bottom; sp.Angle = 120; sp.Brightness = 1.6; sp.Range = 26
			sp.Color = Color3.fromRGB(255, 176, 100); sp.Shadows = false; sp.Parent = att
			halo(att, 8, Color3.fromRGB(255, 150, 62), 0.955, 2.5)
		elseif prop == "brazier" then
			halo(att, 6, Color3.fromRGB(255, 120, 40), 0.96, 2.5)
		end
	end
end
for _, l in workspace:GetDescendants() do
	if l:IsA("PointLight") and l.Parent and l.Parent.Name == "L" then
		if l:GetAttribute("DayBrightness") == nil then l:SetAttribute("DayBrightness", l.Brightness) end
		l.Brightness = 0.75; l.Color = Color3.fromRGB(255, 188, 125)
	end
end
local bl = L:FindFirstChildOfClass("BloomEffect")
bl.Threshold = 1.2; bl.Intensity = 0.7
