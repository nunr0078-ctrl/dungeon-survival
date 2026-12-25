-- 이 기기가 폰 · 태블릿인가(키보드 없이 손가락으로만). 덜 그릴지 정하는 곳(client/FarCull · Floor2Fx · Floor3Fx)이 같이 씀
--   스튜디오에서 폰 설정으로 재 보려면: 플레이하기 전에 ReplicatedStorage 속성 DevPhone = true (게임에서는 안 먹음)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Device = {}
Device.PHONE = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or (RunService:IsStudio() and ReplicatedStorage:GetAttribute("DevPhone") == true)

return Device
