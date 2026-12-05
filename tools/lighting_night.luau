-- 마을 조명: 완전 밤 (12-05 15시 20분, 사용자 「해 질 녘 말고 완전 밤으로」)
-- 스튜디오 명령줄(편집 모드)에 붙여 넣으면 재현된다. 해 질 녘으로 되돌리려면 tools/lighting_dusk.luau
local L = game.Lighting
local rgb = Color3.fromRGB
L.ClockTime = 0 -- 자정: 달이 높고 별이 많이 보임
L.Brightness = 1.6
L.Ambient = rgb(40, 42, 62)
L.OutdoorAmbient = rgb(70, 76, 108)
L.ExposureCompensation = 0
L.ColorShift_Top = rgb(150, 170, 220) -- 푸른 달빛
L.ColorShift_Bottom = rgb(20, 22, 40)
L.EnvironmentSpecularScale = 0.6
local a = L.Atmosphere
a.Density = 0.35; a.Offset = 0.1; a.Color = rgb(62, 72, 104); a.Decay = rgb(22, 26, 44); a.Glare = 0; a.Haze = 1.2
L.SunRays.Intensity = 0
local cc = L:FindFirstChild("DuskGrade") or L:FindFirstChild("NightGrade")
cc.Name = "NightGrade"; cc.Brightness = 0; cc.Contrast = 0.14; cc.Saturation = -0.05; cc.TintColor = rgb(205, 214, 255)
L.Sky.StarCount = 3000
-- 그대로 둔 것: 하늘 상자(기본 하늘), Bloom 0.85/40/1.05, DepthOfField, 가로등·화로 불빛
