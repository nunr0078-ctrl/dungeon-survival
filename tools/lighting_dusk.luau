-- 마을 조명: 해 질 녘 (12-05 사용자 선택)
-- 방향: 밝은 게임이 아님 → 낮게 깔린 노을빛 + 푸른 하늘 그늘, 가로등·화로가 사는 시간대.
-- Studio 명령 모음에서 실행. 이전 낮 값은 Lighting 속성 Day_* 에 보관됨.
local L = game:GetService("Lighting")
for _, k in { "ClockTime", "GeographicLatitude", "Brightness", "Ambient", "OutdoorAmbient", "ColorShift_Top", "EnvironmentSpecularScale", "ExposureCompensation", "ShadowSoftness" } do
	if L:GetAttribute("Day_" .. k) == nil then L:SetAttribute("Day_" .. k, L[k]) end
end

-- 해: 서쪽(−X) 낮은 고도(약 13°) → 큰길(남북)에 긴 그림자가 옆으로 눕는다
L.ClockTime = 17.15
L.GeographicLatitude = 20
L.Brightness = 2.8
L.Ambient = Color3.fromRGB(78, 64, 68)
L.OutdoorAmbient = Color3.fromRGB(128, 100, 96)
L.ColorShift_Top = Color3.fromRGB(255, 168, 108)
L.ColorShift_Bottom = Color3.fromRGB(40, 30, 45)
L.EnvironmentSpecularScale = 0.5
L.ShadowSoftness = 0.25
L.ExposureCompensation = 0

-- 대기: 노을 쪽은 분홍·주황, 먼 곳은 보랏빛 회색으로 흐림 (안개 진하기는 city_backdrop.luau 값 유지)
local atm = L:FindFirstChildOfClass("Atmosphere")
atm.Color = Color3.fromRGB(196, 163, 148)
atm.Decay = Color3.fromRGB(104, 82, 94)
atm.Glare = 0.45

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
