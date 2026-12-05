-- 마을 조명: 해가 거의 다 진 해 질 녘 (12-05 15시 50분, 사용자 「완전 밤 말고 해가 거의 다 져서 하늘에 빨강도 있는데 검정이 훨씬 많은 — 너무 어두우면 분위기가 죽음」)
-- 스튜디오 명령줄(편집 모드)에 붙여 넣으면 재현. 옛 값: tools/lighting_dusk.luau(해 질 녘), tools/lighting_night.luau(완전 밤)
local L = game.Lighting
local rgb = Color3.fromRGB
L.ClockTime = 18.05 -- 해가 지평선에 걸침(위도 20): 하늘 위는 검고 서쪽 끝만 붉은 띠
L.GeographicLatitude = 20
L.Brightness = 2.0
L.Ambient = rgb(84, 66, 84) -- 어둡지만 형태는 보이게
L.OutdoorAmbient = rgb(128, 98, 112)
L.ExposureCompensation = 0.1
L.ColorShift_Top = rgb(255, 125, 85)
L.ColorShift_Bottom = rgb(30, 20, 40)
L.EnvironmentSpecularScale = 0.8
local a = L.Atmosphere
a.Density = 0.36; a.Offset = 0.12; -- (0.26/0/1.0으로 옅게 해 봤다가 사용자 「전처럼」으로 되돌림)
 a.Color = rgb(150, 86, 78); a.Decay = rgb(58, 32, 52); a.Glare = 0.35; a.Haze = 1.5
L.SunRays.Intensity = 0.04
local cc = L:FindFirstChild("LateDuskGrade") or L:FindFirstChild("NightGrade") or L:FindFirstChild("DuskGrade")
cc.Name = "LateDuskGrade"; cc.Brightness = 0; cc.Contrast = 0.15; cc.Saturation = 0.02; cc.TintColor = rgb(255, 226, 220)
